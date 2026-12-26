import DODDomain
import Foundation
import Testing

@testable import DODFeatureSaved

@MainActor
@Suite struct ShoppingListViewModelReAddTests {
    private let chili = ShoppingListViewModelTests.recipe(id: 1, title: "Chili", ingredients: ["beans", "salt"])

    @Test func addingAgainUnchecksItsLines() throws {
        let viewModel = ShoppingListViewModel(items: [], store: nil)
        viewModel.add(recipes: [chili])
        let beans = try #require(viewModel.items.first)
        viewModel.toggleChecked(beans)
        viewModel.add(recipes: [chili])
        #expect(!viewModel.isChecked(beans))
        #expect(viewModel.items.count == 2)
    }

    @Test func addingAnotherRecipeKeepsTheCheck() throws {
        let viewModel = ShoppingListViewModel(items: [], store: nil)
        viewModel.add(recipes: [chili])
        let beans = try #require(viewModel.items.first)
        viewModel.toggleChecked(beans)
        viewModel.add(recipes: [ShoppingListViewModelTests.recipe(id: 2, title: "Bread", ingredients: ["flour"])])
        #expect(viewModel.isChecked(beans))
    }

    @Test func addingNoRecipesKeepsTheCheck() throws {
        let viewModel = ShoppingListViewModel(items: [], store: nil)
        viewModel.add(recipes: [chili])
        let beans = try #require(viewModel.items.first)
        viewModel.toggleChecked(beans)
        viewModel.add(recipes: [])
        #expect(viewModel.isChecked(beans))
    }
}
