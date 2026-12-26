import Foundation
import Testing

@testable import DODFeatureSaved

@Suite struct ShoppingListStoreReAddTests {
    private func makeStore() throws -> ShoppingListStore {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        return ShoppingListStore(defaults: defaults)
    }

    private func row(_ text: String, recipe: String = "Chili") -> ShoppingListViewModel.Item {
        ShoppingListViewModel.Item(ingredientText: text, recipeTitle: recipe, aisle: .other)
    }

    @Test func addingAgainUnchecksTheRow() throws {
        let store = try makeStore()
        let beans = row("beans")
        store.save(items: [beans], checked: [beans.id], alreadyHave: [])
        #expect(store.append(rows: [row("beans")]) == 1)
        #expect(store.load()?.checkedIDs.isEmpty == true)
        #expect(store.load()?.items.count == 1)
    }

    @Test func otherCheckedRowsStayChecked() throws {
        let store = try makeStore()
        let beans = row("beans")
        let salt = row("salt", recipe: "Bread")
        store.save(items: [beans, salt], checked: [beans.id, salt.id], alreadyHave: [])
        #expect(store.append(rows: [row("beans")]) == 1)
        #expect(store.load().map { Set($0.checkedIDs) } == [salt.id])
    }

    @Test func addingAnUncheckedRowAgainAddsNothing() throws {
        let store = try makeStore()
        store.save(items: [row("beans")], checked: [], alreadyHave: [])
        #expect(store.append(rows: [row("beans")]) == 0)
    }

    @Test func addingNothingChangesNothing() throws {
        let store = try makeStore()
        let beans = row("beans")
        store.save(items: [beans], checked: [beans.id], alreadyHave: [])
        #expect(store.append(rows: []) == 0)
        #expect(store.load().map { Set($0.checkedIDs) } == [beans.id])
    }
}
