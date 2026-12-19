import DODDomain
import Foundation
import Testing

@testable import DODFeatureSearch

/// DUT-3101 — the catalog's lifecycle: disk round trip, background refresh,
/// stale refresh, and offline back-off.
@Suite("SearchCatalogStore") struct SearchCatalogStoreTests {

    final class Clock: @unchecked Sendable {
        var date = Date(timeIntervalSince1970: 1_800_000_000)
    }

    final class FetchCounter: @unchecked Sendable {
        var calls = 0
        var shouldThrow = false
    }

    static func tempFile() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("catalog-\(UUID().uuidString).json")
    }

    static func fetch(_ counter: FetchCounter) -> SearchCatalogStore.Fetch {
        {
            counter.calls += 1
            if counter.shouldThrow { throw URLError(.notConnectedToInternet) }
            return SearchCatalogFixtures.entries
        }
    }

    @Test func noCatalogMeansNoSearchUntilTheDownloadLands() async {
        let counter = FetchCounter()
        let store = SearchCatalogStore(fileURL: nil)
        #expect(await store.search("chicken", fetch: Self.fetch(counter)) == nil)
        await store.waitForRefresh()
        #expect(counter.calls == 1)
        let result = await store.search("chicken", fetch: Self.fetch(counter))
        #expect(result?.titleMatches.map(\.id) == [1, 2, 7])
        #expect(counter.calls == 1)
    }

    @Test func aDownloadedCatalogSurvivesRelaunch() async {
        let file = Self.tempFile()
        defer { try? FileManager.default.removeItem(at: file) }
        await SearchCatalogStore(fileURL: file).install(SearchCatalogFixtures.entries)

        let relaunched = SearchCatalogStore(fileURL: file)
        #expect(await relaunched.currentIndex()?.count == SearchCatalogFixtures.entries.count)
    }

    @Test func aStaleCatalogStillAnswersWhileItRefreshes() async {
        let clock = Clock()
        let counter = FetchCounter()
        let store = SearchCatalogStore(fileURL: nil, now: { clock.date })
        await store.install(SearchCatalogFixtures.entries)

        _ = await store.readyIndex(fetch: Self.fetch(counter))
        #expect(counter.calls == 0)

        clock.date += SearchCatalogStore.maxAge + 1
        #expect(await store.readyIndex(fetch: Self.fetch(counter)) != nil)
        await store.waitForRefresh()
        #expect(counter.calls == 1)
    }

    @Test func aFailedDownloadBacksOffBeforeRetrying() async {
        let clock = Clock()
        let counter = FetchCounter()
        counter.shouldThrow = true
        let store = SearchCatalogStore(fileURL: nil, now: { clock.date })

        _ = await store.readyIndex(fetch: Self.fetch(counter))
        await store.waitForRefresh()
        _ = await store.readyIndex(fetch: Self.fetch(counter))
        await store.waitForRefresh()
        #expect(counter.calls == 1)

        clock.date += SearchCatalogStore.retryDelay + 1
        _ = await store.readyIndex(fetch: Self.fetch(counter))
        await store.waitForRefresh()
        #expect(counter.calls == 2)
    }

    @Test func anEmptyDownloadNeverReplacesTheCatalog() async {
        let store = SearchCatalogStore(fileURL: nil)
        await store.install(SearchCatalogFixtures.entries)
        await store.install([])
        #expect(await store.currentIndex()?.count == SearchCatalogFixtures.entries.count)
    }
}
