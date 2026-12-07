import DODDomain
import DODNetworking
import DODPersistence
import Foundation
import Testing

@testable import DODFeatureSaved

@Suite("Saved offline-sync dependencies (DUT-131)")
@MainActor
struct SavedOfflineSyncDependenciesTests {

    @Test func labelReadsReadyOfTotal() {
        #expect(OfflineSyncStatus(ready: 12, total: 14).label == "12 of 14 saved recipes ready offline")
        let big = OfflineSyncStatus(ready: 1_000_000, total: 2_000_000)
        #expect(big.label == "1000000 of 2000000 saved recipes ready offline")
    }

    @Test func isCompleteOnlyWhenNothingPending() {
        #expect(OfflineSyncStatus(ready: 3, total: 3).isComplete)
        #expect(OfflineSyncStatus(ready: 0, total: 0).isComplete)
        #expect(!OfflineSyncStatus(ready: 2, total: 3).isComplete)
    }

    @Test func defaultsAreEmptyAndOff() async throws {
        let deps = FakeSavedDependencies()
        let status = try await deps.offlineSyncStatus()
        let downloaded = try await deps.downloadAllSaved()
        let keep = await deps.keepSavedOffline()
        #expect(status == OfflineSyncStatus(ready: 0, total: 0))
        #expect(downloaded == 0)
        #expect(!keep)
    }

    @Test func liveEmptyStoreHasNothingToDo() async throws {
        let deps = makeLive(store: RecipeStore(modelContainer: try RecipeStore.inMemoryContainer()))
        let status = try await deps.offlineSyncStatus()
        let downloaded = try await deps.downloadAllSaved()
        #expect(status == OfflineSyncStatus(ready: 0, total: 0))
        #expect(downloaded == 0)
    }

    /// The hero fetch has no stub, so it fails: the recipe still counts as downloaded.
    @Test func liveDownloadsEveryPendingSaved() async throws {
        let store = RecipeStore(modelContainer: try RecipeStore.inMemoryContainer())
        for id in 1...2 {
            try await store.mergeDetail(try makeRecipe(id: id))
            try await store.markSaved(id: id)
        }
        let deps = makeLive(store: store)
        let before = try await deps.offlineSyncStatus()
        #expect(before == OfflineSyncStatus(ready: 0, total: 2))
        let downloaded = try await deps.downloadAllSaved()
        let after = try await deps.offlineSyncStatus()
        let again = try await deps.downloadAllSaved()
        #expect(downloaded == 2)
        #expect(after == OfflineSyncStatus(ready: 2, total: 2))
        #expect(after.isComplete)
        #expect(again == 0)
    }

    private func makeLive(store: RecipeStore) -> LiveSavedDependencies {
        let loader = ImageLoader(httpClient: FakeHTTPClient())
        return LiveSavedDependencies(store: store, imageLoader: loader, monitor: NetworkMonitor())
    }

    private func makeRecipe(id: Int) throws -> Recipe {
        guard let url = URL(string: "https://www.dutchovendaddy.com/recipe-\(id)/") else {
            throw URLError(.badURL)
        }
        return Recipe(
            id: id,
            slug: "recipe-\(id)",
            title: "Recipe \(id)",
            excerpt: "Test recipe.",
            canonicalURL: url,
            heroImage: URL(string: "https://www.dutchovendaddy.com/hero-\(id).jpg"),
            publishedAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
    }
}
