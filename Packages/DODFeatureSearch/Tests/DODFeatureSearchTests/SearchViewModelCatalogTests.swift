import DODDomain
import Foundation
import Testing

@testable import DODFeatureSearch

/// DUT-3101 — the view model answers from the on-device catalog when there is
/// one, and falls back to the server search when there isn't.
@MainActor
@Suite("SearchViewModel on-device catalog path") struct SearchViewModelCatalogTests {

    static func makeViewModel(_ dependencies: FakeSearchDependencies) -> SearchViewModel {
        SearchViewModel(dependencies: dependencies, recentSearches: SearchViewModelPagingTests.scratchRecents())
    }

    @Test func aCatalogAnswersWithoutTheServer() async {
        let dependencies = FakeSearchDependencies()
        dependencies.catalog = SearchCatalogFixtures.index
        let viewModel = Self.makeViewModel(dependencies)

        viewModel.query = "chicken"
        await viewModel.runImmediateSearch()

        #expect(viewModel.state == .results)
        #expect(viewModel.items.map(\.id) == [1, 2, 7])
        #expect(dependencies.searches.isEmpty)
        #expect(dependencies.catalogSearches == ["chicken"])
    }

    @Test func theUsingTierComesFromTheCatalog() async {
        let dependencies = FakeSearchDependencies()
        dependencies.catalog = SearchCatalogFixtures.index
        let viewModel = Self.makeViewModel(dependencies)

        viewModel.query = "garlic"
        await viewModel.runImmediateSearch()

        #expect(viewModel.items.map(\.id) == [9])
        #expect(viewModel.ingredientItems.map(\.id) == [1])
    }

    @Test func noCatalogFallsBackToTheServer() async {
        let dependencies = FakeSearchDependencies()
        dependencies.results["chicken"] = [SearchViewModelPagingTests.item(42)]
        let viewModel = Self.makeViewModel(dependencies)

        viewModel.query = "chicken"
        await viewModel.runImmediateSearch()

        #expect(dependencies.searches == ["chicken"])
        #expect(viewModel.items.map(\.id) == [42])
    }

    @Test func anEmptyCatalogResultIsNoResultsEvenOffline() async {
        let dependencies = FakeSearchDependencies()
        dependencies.catalog = SearchCatalogFixtures.index
        dependencies.online = false
        let viewModel = Self.makeViewModel(dependencies)

        viewModel.query = "lobster bisque"
        await viewModel.runImmediateSearch()

        #expect(viewModel.state == .noResults)
    }

    @Test func aDescribedNeedFillsTheMainListOnly() async {
        let dependencies = FakeSearchDependencies()
        dependencies.catalog = SearchCatalogFixtures.index
        let viewModel = Self.makeViewModel(dependencies)

        viewModel.query = "chicken under 40 minutes"
        await viewModel.runImmediateSearch()

        #expect(viewModel.items.map(\.id) == [1])
        #expect(viewModel.ingredientItems.isEmpty)
    }

    @Test func warmingForwardsToTheDependencies() async {
        let dependencies = FakeSearchDependencies()
        let viewModel = Self.makeViewModel(dependencies)
        await viewModel.warmSearchCatalog()
        #expect(dependencies.warmCatalogCount == 1)
    }
}
