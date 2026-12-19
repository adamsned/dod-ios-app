import DODDomain
import DODSupport
import Foundation

/// DUT-3101: owns the on-device search catalog's lifecycle.
///
/// - Reads the last catalog from disk (Caches, so iOS may purge it; it's just
///   re-downloaded) the first time Search asks.
/// - Refreshes it in the background when missing or older than `maxAge`,
///   never making a search wait on the network.
/// - Runs catalog searches off the main actor (the word model lookups and
///   ~280-post scan take a few ms; this keeps typing smooth).
///
/// Until the first download lands (first launch, offline), `index` is nil and
/// Search uses the existing WordPress path unchanged.
public actor SearchCatalogStore {

    public static let shared = SearchCatalogStore()

    public typealias Fetch = @Sendable () async throws -> [SearchCatalogEntry]

    /// How old a catalog may get before a background refresh. New recipes post
    /// a few times a week, so a few hours keeps Search current without churn.
    static let maxAge: TimeInterval = 6 * 60 * 60
    /// After a failed download (offline), wait this long before retrying.
    static let retryDelay: TimeInterval = 30

    private struct Snapshot: Codable {
        static let currentVersion = 1
        let version: Int
        let builtAt: Date
        let entries: [SearchCatalogEntry]
    }

    private let fileURL: URL?
    private let now: @Sendable () -> Date
    private var index: SearchCatalogIndex?
    private var builtAt: Date?
    private var didReadDisk = false
    private var refreshTask: Task<Void, Never>?
    private var lastFailure: Date?
    private lazy var neighbors: any WordNeighborProvider = NLWordNeighbors()

    /// `fileURL: nil` keeps the catalog in memory only (tests).
    public init(fileURL: URL? = SearchCatalogStore.defaultFileURL, now: @escaping @Sendable () -> Date = Date.init) {
        self.fileURL = fileURL
        self.now = now
    }

    public static var defaultFileURL: URL? {
        FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?
            .appendingPathComponent("SearchCatalog-v\(Snapshot.currentVersion).json")
    }

    /// The catalog as it stands, read from disk if needed. Never fetches.
    public func currentIndex() -> SearchCatalogIndex? {
        readDiskIfNeeded()
        return index
    }

    /// The catalog as it stands, kicking a background refresh when it is
    /// missing or stale. Returns immediately; never waits on the network.
    public func readyIndex(fetch: @escaping Fetch) -> SearchCatalogIndex? {
        readDiskIfNeeded()
        if needsRefresh { startRefresh(fetch) }
        return index
    }

    /// Search the catalog, or `nil` when there isn't one yet (the caller falls
    /// back to the server search).
    public func search(_ query: String, fetch: @escaping Fetch) -> CatalogSearchResult? {
        guard let index = readyIndex(fetch: fetch) else { return nil }
        return index.search(query, neighbors: neighbors)
    }

    /// Wait for an in-flight refresh (tests, and a caller that has nothing
    /// better to do).
    public func waitForRefresh() async {
        await refreshTask?.value
    }

    /// Install a freshly downloaded catalog (also the test seam).
    public func install(_ entries: [SearchCatalogEntry], builtAt date: Date? = nil) {
        guard !entries.isEmpty else { return }
        let stamp = date ?? now()
        index = SearchCatalogIndex(entries: entries)
        builtAt = stamp
        didReadDisk = true
        write(Snapshot(version: Snapshot.currentVersion, builtAt: stamp, entries: entries))
    }

    // MARK: - Private

    private var needsRefresh: Bool {
        if let lastFailure, now().timeIntervalSince(lastFailure) < Self.retryDelay { return false }
        guard index != nil, let builtAt else { return true }
        return now().timeIntervalSince(builtAt) > Self.maxAge
    }

    private func startRefresh(_ fetch: @escaping Fetch) {
        guard refreshTask == nil else { return }
        refreshTask = Task {
            do {
                let entries = try await fetch()
                self.install(entries)
                self.lastFailure = nil
            } catch {
                self.lastFailure = self.now()
                DODLog.network.error("search catalog refresh failed: \(String(describing: error))")
            }
            self.refreshTask = nil
        }
    }

    private func readDiskIfNeeded() {
        guard !didReadDisk else { return }
        didReadDisk = true
        guard let fileURL, let data = try? Data(contentsOf: fileURL) else { return }
        guard let snapshot = try? Self.decoder.decode(Snapshot.self, from: data),
            snapshot.version == Snapshot.currentVersion, !snapshot.entries.isEmpty
        else { return }
        index = SearchCatalogIndex(entries: snapshot.entries)
        builtAt = snapshot.builtAt
    }

    private func write(_ snapshot: Snapshot) {
        guard let fileURL, let data = try? Self.encoder.encode(snapshot) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    private static let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    private static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()
}
