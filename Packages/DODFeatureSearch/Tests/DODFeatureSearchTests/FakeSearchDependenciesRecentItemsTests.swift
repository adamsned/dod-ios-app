import DODDomain
import Testing

@testable import DODFeatureSearch

@Suite("FakeSearchDependencies recent items (DUT-1831)")
struct FakeSearchDependenciesRecentItemsTests {
    @Test func emptyPoolReturnsNoItems() async throws {
        let items = try await FakeSearchDependencies().recentCachedListItems(limit: 5)
        #expect(items.isEmpty)
    }

    @Test func poolIsCappedAtLimit() async throws {
        let fake = FakeSearchDependencies()
        fake.recentCachedItems = [
            SemanticRankerFixtures.item(1, "Stew"),
            SemanticRankerFixtures.item(2, "Pie"),
        ]
        let items = try await fake.recentCachedListItems(limit: 1)
        #expect(items.map(\.id) == [1])
    }
}
