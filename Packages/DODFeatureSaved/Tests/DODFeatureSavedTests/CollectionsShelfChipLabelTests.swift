import Testing

@testable import DODFeatureSaved

/// DUT-3260: the VoiceOver label for a collection chip.
struct CollectionsShelfChipLabelTests {

    @Test func countReadsAsRecipes() {
        #expect(CollectionsShelf.chipLabel(name: "Dinners", count: 0) == "Dinners, 0 recipes")
        #expect(CollectionsShelf.chipLabel(name: "Dinners", count: 1) == "Dinners, 1 recipe")
        #expect(CollectionsShelf.chipLabel(name: "Dinners", count: 12) == "Dinners, 12 recipes")
    }

    @Test func veryLongNameIsKeptWhole() {
        let name = String(repeating: "Soup ", count: 100)
        #expect(CollectionsShelf.chipLabel(name: name, count: 2) == "\(name), 2 recipes")
    }
}
