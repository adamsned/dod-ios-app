import Foundation
import XCTest

@testable import DODFeatureSaved

@MainActor
final class ShoppingListTypedItemTests: XCTestCase {
    func testTypedItemIsTrimmedGroupedAndPersisted() throws {
        let defaults = try XCTUnwrap(UserDefaults(suiteName: UUID().uuidString))
        let store = ShoppingListStore(defaults: defaults)
        let viewModel = ShoppingListViewModel(store: store)

        viewModel.addItem(text: "  Charcoal ")
        viewModel.addItem(text: "   ")

        XCTAssertEqual(viewModel.visibleItems.map(\.ingredientText), ["Charcoal"])
        XCTAssertEqual(viewModel.visibleItems.map(\.recipeTitle), ["My Items"])
        XCTAssertEqual(ShoppingListViewModel(store: store).visibleItems.count, 1)
    }
}
