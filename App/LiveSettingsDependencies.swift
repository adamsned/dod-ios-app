import DODFeatureFeed
import DODPersistence
import DODSupport
import Foundation

// MARK: - US-41 / AC-41.3 (T-703) live Settings wiring

/// Production conformance to ``SettingsDependencies``. Holds a
/// `@Sendable` closure that persists the opt-in flag (DUT-6 — there is no
/// mid-session container rebuild any more; the flag is the launch-time
/// source of truth) and a status provider that reads the App-target
/// CloudKit mirror observer's latest coarse status (cause B).
///
/// Extracted from `AppDependencies.swift` so that file stays under the
/// SwiftLint 400-line `file_length` cap after the Phase b (T-740)
/// `ProfilePhotoStore` wiring was added at the composition root.
///
/// Spec trace: US-41 AC-41.3, AC-41.4; CL-89; DUT-6.
struct LiveSettingsDependencies: SettingsDependencies {

    typealias FlagWrite = @Sendable (Bool) async -> Void
    typealias StatusProvider = @Sendable () -> CloudKitSyncStatus
    // DUT-417 — profile-stats data loaders + the journal edit, injected from
    // the composition root so this struct stays a thin `RecipeStore` adapter.
    typealias CookLogsLoad = @Sendable () async throws -> [CookLogEntry]
    typealias CountLoad = @Sendable () async throws -> Int
    typealias CookLogWrite = @Sendable (CookLogEntry) async throws -> Void
    // DUT-514 — delete one journal entry by id (cascades its photo in the store).
    typealias CookLogDelete = @Sendable (UUID) async throws -> Void
    // DUT-162 — build the "Export My Data" file and return its URL to share.
    typealias ExportLoad = @Sendable () async throws -> URL?

    let flagWrite: FlagWrite
    let statusProvider: StatusProvider
    let cookLogsLoad: CookLogsLoad
    let categoriesLoad: @Sendable ([Int]) async -> [Int: String]
    let savedCountLoad: CountLoad
    let ratingCountLoad: CountLoad
    // DUT-160 — Shopping List item count for the Privacy Dashboard's On Device
    // bucket (the list is App-Group `UserDefaults`, not the SwiftData store).
    let shoppingCountLoad: CountLoad
    let cookLogWrite: CookLogWrite
    let cookLogDelete: CookLogDelete
    let exportLoad: ExportLoad

    init(
        flagWrite: @escaping FlagWrite,
        statusProvider: @escaping StatusProvider = { .off },
        cookLogsLoad: @escaping CookLogsLoad = { [] },
        categoriesLoad: @escaping @Sendable ([Int]) async -> [Int: String] = { _ in [:] },
        savedCountLoad: @escaping CountLoad = { 0 },
        ratingCountLoad: @escaping CountLoad = { 0 },
        shoppingCountLoad: @escaping CountLoad = { 0 },
        cookLogWrite: @escaping CookLogWrite = { _ in },
        cookLogDelete: @escaping CookLogDelete = { _ in },
        exportLoad: @escaping ExportLoad = { nil }
    ) {
        self.flagWrite = flagWrite
        self.statusProvider = statusProvider
        self.cookLogsLoad = cookLogsLoad
        self.categoriesLoad = categoriesLoad
        self.savedCountLoad = savedCountLoad
        self.ratingCountLoad = ratingCountLoad
        self.shoppingCountLoad = shoppingCountLoad
        self.cookLogWrite = cookLogWrite
        self.cookLogDelete = cookLogDelete
        self.exportLoad = exportLoad
    }

    /// DUT-3213 — each cooked recipe's first category, from the recipes cached on this device.
    static func categories(in store: RecipeStore) -> @Sendable ([Int]) async -> [Int: String] {
        { ids in
            var names: [Int: String] = [:]
            for id in Set(ids) {
                names[id] = (try? await store.recipeWithoutTouching(id: id))?.recipeCategory.first
            }
            return names
        }
    }

    func setCloudSyncOptIn(_ enabled: Bool) async {
        await flagWrite(enabled)
    }

    func cloudSyncOptInValue() -> Bool {
        RecipeStore.cloudKitSyncOptIn()
    }

    func currentCloudSyncStatus() -> CloudKitSyncStatus {
        statusProvider()
    }

    // MARK: - Profile stats (DUT-417)

    func cookLogs() async throws -> [CookLogEntry] { try await cookLogsLoad() }
    func recipeCategories(ids: [Int]) async -> [Int: String] { await categoriesLoad(ids) }
    func savedRecipeCount() async throws -> Int { try await savedCountLoad() }
    func userRatingCount() async throws -> Int { try await ratingCountLoad() }
    func shoppingListItemCount() async throws -> Int { try await shoppingCountLoad() }
    func updateCookLog(_ entry: CookLogEntry) async throws { try await cookLogWrite(entry) }
    func deleteCookLog(id: UUID) async throws { try await cookLogDelete(id) }

    // MARK: - Export My Data (DUT-162)

    func exportMyData() async throws -> URL? { try await exportLoad() }
}
