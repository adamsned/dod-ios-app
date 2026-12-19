import DODDomain
import Foundation
import Testing

@testable import DODFeatureSearch

@MainActor
@Suite("SearchViewModel semantic fallback (DUT-1027)") struct SearchViewModelSemanticTests {
    static let sentence = "something hearty with chicken for a cold night"

    @Test func naturalQueryUsesSemanticRanking() async {
        let deps = FakeSearchDependencies()
        deps.recentCachedItems = [Self.makeItem(1), Self.makeItem(2)]
        deps.semanticRankResult = [Self.makeItem(2)]
        let viewModel = SearchViewModel(dependencies: deps, recentSearches: Self.scratchRecents())
        let result = await viewModel.semanticFallbackIfEmpty(
            merged: [],
            contentMatches: [],
            localItems: [],
            trimmed: Self.sentence
        )
        #expect(result.map(\.id) == [2])
        #expect(deps.semanticRankCalls == [Self.sentence])
    }

    static func makeItem(_ id: Int) -> RecipeListItem {
        RecipeListItem(
            id: id,
            title: "Recipe \(id)",
            excerpt: "Excerpt",
            publishedAt: Date(timeIntervalSince1970: 1_700_000_000)
        )
    }

    static func scratchRecents() -> RecentSearches {
        let suiteName = "dod.searchSemanticTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard
        defaults.removePersistentDomain(forName: suiteName)
        return RecentSearches(defaults: defaults, storageKey: "recents")
    }
}
