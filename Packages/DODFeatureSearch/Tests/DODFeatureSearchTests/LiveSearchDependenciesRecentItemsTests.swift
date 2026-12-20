import DODDomain
import DODNetworking
import DODPersistence
import Foundation
import Testing

@testable import DODFeatureSearch

@Suite("LiveSearchDependencies.recentCachedListItems (DUT-1831)")
struct LiveSearchDependenciesRecentItemsTests {
    private func makeStore() throws -> RecipeStore {
        RecipeStore(modelContainer: try RecipeStore.inMemoryContainer())
    }

    private func makeDeps(store: RecipeStore) -> LiveSearchDependencies {
        LiveSearchDependencies(
            client: WPRestClient(httpClient: FakeHTTPClient()),
            store: store,
            monitor: NetworkMonitor.shared
        )
    }

    private func item(_ recipeID: Int, title: String = "Stew") -> RecipeListItem {
        let date = Date(timeIntervalSince1970: TimeInterval(recipeID))
        return RecipeListItem(id: recipeID, title: title, excerpt: "x", publishedAt: date)
    }

    @Test func emptyStoreReturnsNoItems() async throws {
        let deps = makeDeps(store: try makeStore())
        let items = try await deps.recentCachedListItems(limit: 10)
        #expect(items.isEmpty)
    }

    @Test func nonPositiveLimitReturnsNoItems() async throws {
        let store = try makeStore()
        try await store.cache(listItems: [item(1)])
        let deps = makeDeps(store: store)
        let zero = try await deps.recentCachedListItems(limit: 0)
        let negative = try await deps.recentCachedListItems(limit: -1)
        #expect(zero.isEmpty)
        #expect(negative.isEmpty)
    }

    @Test func returnsNewestFirstUpToLimit() async throws {
        let store = try makeStore()
        try await store.cache(listItems: [item(1), item(3), item(2)])
        let items = try await makeDeps(store: store).recentCachedListItems(limit: 2)
        #expect(items.map(\.id) == [3, 2])
    }

    @Test func keepsVeryLongTitle() async throws {
        let store = try makeStore()
        let title = String(repeating: "a", count: 10_000)
        try await store.cache(listItems: [item(1, title: title)])
        let items = try await makeDeps(store: store).recentCachedListItems(limit: 1000)
        #expect(items.map(\.title) == [title])
    }
}
