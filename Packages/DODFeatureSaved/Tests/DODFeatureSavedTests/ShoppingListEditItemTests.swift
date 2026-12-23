import DODSupport
import Foundation
import Testing

@testable import DODFeatureSaved

@Suite @MainActor struct ShoppingListEditItemTests {
    private func makeStore() throws -> ShoppingListStore {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        return ShoppingListStore(defaults: defaults)
    }

    private func makeModel(store: ShoppingListStore) throws -> (ShoppingListViewModel, ShoppingListViewModel.Item) {
        #expect(store.addItem(text: "2 lbs chuk roast", recipeTitle: "Stew"))
        let model = ShoppingListViewModel(store: store)
        return (model, try #require(model.items.first))
    }

    @Test func editTrimsAndSaves() throws {
        let store = try makeStore()
        let (model, item) = try makeModel(store: store)
        model.editItem(item, text: "  2 lbs chuck roast ")
        #expect(model.items.map(\.ingredientText) == ["2 lbs chuck roast"])
        #expect(store.load()?.items.map(\.ingredientText) == ["2 lbs chuck roast"])
    }

    @Test func blankOrUnchangedIsIgnored() throws {
        let (model, item) = try makeModel(store: try makeStore())
        model.editItem(item, text: "   ")
        model.editItem(item, text: "")
        model.editItem(item, text: " 2 lbs chuk roast ")
        #expect(model.items == [item])
    }

    @Test func keepsIdTitleAndChecked() throws {
        let (model, item) = try makeModel(store: try makeStore())
        model.toggleChecked(item)
        model.editItem(item, text: "2 lbs chuck roast")
        let edited = try #require(model.items.first)
        #expect(edited.id == item.id)
        #expect(edited.recipeTitle == "Stew")
        #expect(model.isChecked(edited))
    }

    @Test func aisleIsRecomputed() throws {
        let (model, item) = try makeModel(store: try makeStore())
        let text = "1 cup whole milk"
        model.editItem(item, text: text)
        #expect(model.items.first?.aisle == IngredientAisleClassifier.classify(text))
        #expect(model.sections.flatMap(\.items).count == 1)
    }

    @Test func editSurvivesReload() throws {
        let store = try makeStore()
        let (model, item) = try makeModel(store: store)
        model.editItem(item, text: "2 lbs chuck roast")
        let reloaded = ShoppingListViewModel(store: store)
        #expect(reloaded.items.map(\.ingredientText) == ["2 lbs chuck roast"])
        #expect(reloaded.items.first?.id == item.id)
    }

    @Test func veryLongTextIsKept() throws {
        let (model, item) = try makeModel(store: try makeStore())
        let long = String(repeating: "chuck ", count: 500)
        model.editItem(item, text: long)
        #expect(model.items.first?.ingredientText == long.trimmingCharacters(in: .whitespaces))
    }

    @Test func unknownItemIsIgnored() throws {
        let (model, item) = try makeModel(store: try makeStore())
        let stranger = ShoppingListViewModel.Item(ingredientText: "x", recipeTitle: "y", aisle: .other)
        model.editItem(stranger, text: "salt")
        #expect(model.items == [item])
    }
}
