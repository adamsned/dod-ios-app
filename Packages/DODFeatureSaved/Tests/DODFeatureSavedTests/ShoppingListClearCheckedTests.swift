import DODDomain
import DODSupport
import Foundation
import Testing

@testable import DODFeatureSaved

/// DUT-3194 — `clearChecked()` removes only the checked rows and persists.
@MainActor
@Suite("ShoppingList clear checked (DUT-3194)") struct ShoppingListClearCheckedTests {

    @Test func removesOnlyCheckedRowsInOrder() {
        let rows = Self.rows(4)
        let viewModel = ShoppingListViewModel(items: rows, store: nil)
        viewModel.toggleChecked(rows[1])
        viewModel.toggleChecked(rows[3])
        #expect(viewModel.hasCheckedItems)

        viewModel.clearChecked()

        #expect(viewModel.items == [rows[0], rows[2]])
        #expect(viewModel.visibleItems == [rows[0], rows[2]])
        #expect(viewModel.checkedIDs.isEmpty)
        #expect(!viewModel.hasCheckedItems)
    }

    @Test func nothingCheckedChangesNothing() {
        let rows = Self.rows(3)
        let viewModel = ShoppingListViewModel(items: rows, store: nil)
        #expect(!viewModel.hasCheckedItems)

        viewModel.clearChecked()

        #expect(viewModel.items == rows)
        #expect(viewModel.visibleItems == rows)
    }

    @Test func emptyListIsANoOp() {
        let viewModel = ShoppingListViewModel(items: [], store: nil)
        viewModel.clearChecked()
        #expect(viewModel.isEmpty)
        #expect(!viewModel.hasCheckedItems)
    }

    @Test func clearingEveryRowShowsEmptyState() {
        let rows = Self.rows(2)
        let viewModel = ShoppingListViewModel(items: rows, store: nil)
        rows.forEach { viewModel.toggleChecked($0) }

        viewModel.clearChecked()

        #expect(viewModel.isEmpty)
        #expect(viewModel.items.isEmpty)
    }

    @Test func veryLongListClearsOnlyChecked() {
        let rows = Self.rows(500)
        let viewModel = ShoppingListViewModel(items: rows, store: nil)
        for (index, row) in rows.enumerated() where index.isMultiple(of: 2) {
            viewModel.toggleChecked(row)
        }

        viewModel.clearChecked()

        #expect(viewModel.items.count == 250)
        #expect(viewModel.items.first == rows[1])
    }

    @Test func reloadedViewModelHasNoClearedRows() throws {
        let store = try Self.freshStore()
        let rows = Self.rows(3)
        let first = ShoppingListViewModel(items: rows, store: store)
        first.toggleChecked(rows[0])
        first.clearChecked()

        let second = ShoppingListViewModel(store: store)

        #expect(second.items == [rows[1], rows[2]])
        #expect(second.checkedIDs.isEmpty)
    }

    private static func rows(_ count: Int) -> [ShoppingListViewModel.Item] {
        (0..<count).map {
            ShoppingListViewModel.Item(ingredientText: "item \($0)", recipeTitle: "R", aisle: .produce)
        }
    }

    private static func freshStore() throws -> ShoppingListStore {
        let name = "dod.shoppingList.clearChecked.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        return ShoppingListStore(defaults: defaults)
    }
}
