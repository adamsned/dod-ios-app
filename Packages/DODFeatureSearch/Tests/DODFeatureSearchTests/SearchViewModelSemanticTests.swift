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

    @Test func keywordHitsSkipSemantic() async {
        let deps = FakeSearchDependencies()
        deps.recentCachedItems = [Self.makeItem(1)]
        deps.semanticRankResult = [Self.makeItem(1)]
        let viewModel = SearchViewModel(dependencies: deps, recentSearches: Self.scratchRecents())
        let keyword = [Self.makeItem(9)]
        let fromMerged = await viewModel.semanticFallbackIfEmpty(
            merged: keyword,
            contentMatches: [],
            localItems: [],
            trimmed: Self.sentence
        )
        let fromContent = await viewModel.semanticFallbackIfEmpty(
            merged: [],
            contentMatches: keyword,
            localItems: [],
            trimmed: Self.sentence
        )
        let fromLocal = await viewModel.semanticFallbackIfEmpty(
            merged: [],
            contentMatches: [],
            localItems: keyword,
            trimmed: Self.sentence
        )
        #expect(fromMerged.map(\.id) == [9])
        #expect(fromContent.isEmpty)
        #expect(fromLocal.isEmpty)
        #expect(deps.semanticRankCalls.isEmpty)
    }

    @Test func keywordOrEmptyQuerySkipsSemantic() async {
        let deps = FakeSearchDependencies()
        deps.recentCachedItems = [Self.makeItem(1)]
        deps.semanticRankResult = [Self.makeItem(1)]
        let viewModel = SearchViewModel(dependencies: deps, recentSearches: Self.scratchRecents())
        for query in ["chicken", ""] {
            let result = await viewModel.semanticFallbackIfEmpty(
                merged: [],
                contentMatches: [],
                localItems: [],
                trimmed: query
            )
            #expect(result.isEmpty)
        }
        #expect(deps.semanticRankCalls.isEmpty)
    }

    @Test func unavailableRankerReturnsEmpty() async {
        let deps = FakeSearchDependencies()
        deps.recentCachedItems = [Self.makeItem(1)]
        deps.semanticRankResult = nil
        let viewModel = SearchViewModel(dependencies: deps, recentSearches: Self.scratchRecents())
        let result = await viewModel.semanticFallbackIfEmpty(
            merged: [],
            contentMatches: [],
            localItems: [],
            trimmed: Self.sentence
        )
        #expect(result.isEmpty)
        #expect(deps.recentCachedLimits == [SearchViewModel.semanticCandidateLimit])
    }

    @Test func emptyOrFailingCacheSkipsRanker() async {
        let deps = FakeSearchDependencies()
        deps.semanticRankResult = [Self.makeItem(1)]
        let viewModel = SearchViewModel(dependencies: deps, recentSearches: Self.scratchRecents())
        for shouldThrow in [false, true] {
            deps.recentCachedShouldThrow = shouldThrow
            let result = await viewModel.semanticFallbackIfEmpty(
                merged: [],
                contentMatches: [],
                localItems: [],
                trimmed: Self.sentence
            )
            #expect(result.isEmpty)
        }
        #expect(deps.semanticRankCalls.isEmpty)
    }

    @Test func veryLongQueryIsRanked() async {
        let deps = FakeSearchDependencies()
        deps.recentCachedItems = [Self.makeItem(1)]
        deps.semanticRankResult = [Self.makeItem(1)]
        let viewModel = SearchViewModel(dependencies: deps, recentSearches: Self.scratchRecents())
        let query = String(repeating: "hearty chicken ", count: 500)
        let result = await viewModel.semanticFallbackIfEmpty(
            merged: [],
            contentMatches: [],
            localItems: [],
            trimmed: query
        )
        #expect(result.map(\.id) == [1])
        #expect(deps.semanticRankCalls == [query])
    }

    static func runSearch(_ deps: FakeSearchDependencies, query: String) async -> SearchViewModel {
        let viewModel = SearchViewModel(dependencies: deps, recentSearches: scratchRecents())
        viewModel.query = query
        await viewModel.runImmediateSearch()
        return viewModel
    }

    static func rankingDeps() -> FakeSearchDependencies {
        let deps = FakeSearchDependencies()
        deps.recentCachedItems = [makeItem(1), makeItem(2)]
        deps.semanticRankResult = [makeItem(2), makeItem(1)]
        return deps
    }

    @Test func performSearchShowsSemanticResults() async {
        let viewModel = await Self.runSearch(Self.rankingDeps(), query: Self.sentence)
        #expect(viewModel.state == .results)
        #expect(viewModel.items.map(\.id) == [2, 1])
    }

    @Test func performSearchKeepsKeywordResults() async {
        let deps = Self.rankingDeps()
        deps.results[Self.sentence] = [Self.makeItem(9)]
        let viewModel = await Self.runSearch(deps, query: Self.sentence)
        #expect(viewModel.state == .results)
        #expect(viewModel.items.isEmpty)
        #expect(viewModel.ingredientItems.map(\.id) == [9])
        #expect(deps.semanticRankCalls.isEmpty)
    }

    @Test func lowConfidenceRankGivesNoResults() async {
        let deps = Self.rankingDeps()
        deps.semanticRankResult = []
        let viewModel = await Self.runSearch(deps, query: Self.sentence)
        #expect(viewModel.state == .noResults)
        #expect(viewModel.items.isEmpty)
        #expect(deps.semanticRankCalls == [Self.sentence])
    }

    @Test func emptyCacheGivesNoResults() async {
        let deps = Self.rankingDeps()
        deps.recentCachedItems = []
        let viewModel = await Self.runSearch(deps, query: Self.sentence)
        #expect(viewModel.state == .noResults)
        #expect(viewModel.items.isEmpty)
        #expect(deps.semanticRankCalls.isEmpty)
    }

    @Test func offlineSemanticHitShowsResults() async {
        let deps = Self.rankingDeps()
        deps.online = false
        let viewModel = await Self.runSearch(deps, query: Self.sentence)
        #expect(viewModel.state == .results)
        #expect(viewModel.items.map(\.id) == [2, 1])
    }

    @Test func offlineWithoutRankerStaysOffline() async {
        let deps = Self.rankingDeps()
        deps.online = false
        deps.semanticRankResult = nil
        let viewModel = await Self.runSearch(deps, query: Self.sentence)
        #expect(viewModel.state == .offline)
        #expect(viewModel.items.isEmpty)
    }

    @Test func failedSearchWithoutRankerIsError() async {
        let deps = Self.rankingDeps()
        deps.searchShouldThrow = true
        deps.semanticRankResult = nil
        let viewModel = await Self.runSearch(deps, query: Self.sentence)
        #expect(viewModel.state == .error)
        #expect(viewModel.items.isEmpty)
    }

    @Test func blankQueryNeverReachesRanker() async {
        let deps = Self.rankingDeps()
        let viewModel = await Self.runSearch(deps, query: "   ")
        #expect(viewModel.state == .idle)
        #expect(deps.semanticRankCalls.isEmpty)
    }

    @Test func performSearchRanksVeryLongQuery() async {
        let query = String(repeating: "hearty chicken ", count: 500) + "stew"
        let viewModel = await Self.runSearch(Self.rankingDeps(), query: query)
        #expect(viewModel.items.map(\.id) == [2, 1])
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
