import DODFeatureSaved
import Foundation
import Testing

@testable import DODApp

@Suite("Shopping List Payload Edge Tests")
struct ShoppingListPayloadEdgeTests {

    private func item(_ text: String, id: UUID = UUID()) -> ShoppingListViewModel.Item {
        ShoppingListViewModel.Item(id: id, ingredientText: text, recipeTitle: "Stew", aisle: .pantry)
    }

    @Test("Empty items give empty payloads")
    func emptyItems() {
        let snapshot = ShoppingListStore.Snapshot(items: [], checkedIDs: [UUID()], alreadyHaveIDs: [UUID()])
        #expect(ShoppingListItemEntityQuery.payloads(from: snapshot).isEmpty)
    }

    @Test("All items already owned give empty payloads")
    func allAlreadyHave() {
        let first = item("flour")
        let second = item("salt")
        let snapshot = ShoppingListStore.Snapshot(
            items: [first, second],
            checkedIDs: [],
            alreadyHaveIDs: [first.id, second.id]
        )
        #expect(ShoppingListItemEntityQuery.payloads(from: snapshot).isEmpty)
    }

    @Test("Unknown ids change nothing")
    func unknownIDsIgnored() {
        let only = item("flour")
        let snapshot = ShoppingListStore.Snapshot(items: [only], checkedIDs: [UUID()], alreadyHaveIDs: [UUID()])
        let payloads = ShoppingListItemEntityQuery.payloads(from: snapshot)
        #expect(payloads.count == 1)
        #expect(payloads.first?.id == only.id)
        #expect(payloads.first?.isChecked == false)
    }

    @Test("Very long text is kept whole")
    func longTextKept() {
        let longText = String(repeating: "onion ", count: 2_000)
        let snapshot = ShoppingListStore.Snapshot(items: [item(longText)], checkedIDs: [], alreadyHaveIDs: [])
        let payloads = ShoppingListItemEntityQuery.payloads(from: snapshot)
        #expect(payloads.first?.text == longText)
        #expect(payloads.first?.recipeTitle == "Stew")
    }

    @Test("Item order is kept")
    func orderKept() {
        let items = [item("flour"), item("salt"), item("yeast")]
        let snapshot = ShoppingListStore.Snapshot(items: items, checkedIDs: [], alreadyHaveIDs: [])
        let payloads = ShoppingListItemEntityQuery.payloads(from: snapshot)
        #expect(payloads.map(\.id) == items.map(\.id))
        #expect(payloads.map(\.text) == ["flour", "salt", "yeast"])
    }
}
