import DODDomain
import Foundation
import Testing

@testable import DODFeatureSearch

/// DUT-3101 — the on-device catalog's keyword pass: AND matching across
/// fields, tiering, typo correction, and course / cuisine promotion.
@Suite("SearchCatalogIndex keyword search") struct SearchCatalogIndexTests {

    let index = SearchCatalogFixtures.index

    @Test func titleHitsLeadTheMainList() {
        let result = index.search("chicken")
        #expect(result.titleMatches.map(\.id) == [1, 2, 7])
        #expect(result.usingMatches.isEmpty)
        #expect(result.isMeaningBased == false)
    }

    @Test func ingredientOnlyHitsLandInTheUsingTier() {
        let result = index.search("tomatoes")
        let all = Set((result.titleMatches + result.usingMatches).map(\.id))
        #expect(all == [6, 8])
        #expect(result.usingMatches.map(\.id).contains(6))
    }

    @Test func everyWordMustMatchSomewhere() {
        let result = index.search("chicken rice")
        #expect((result.titleMatches + result.usingMatches).map(\.id) == [2])
    }

    @Test func aSwappedLetterTypoIsCorrected() {
        #expect(index.search("chikcen").titleMatches.map(\.id) == [1, 2, 7])
        #expect(SearchText.distance("chikcen", "chicken", limit: 2) == 1)
    }

    @Test func diacriticsFold() {
        let result = index.search("jalapeno")
        #expect(result.titleMatches.map(\.id) == [5])
    }

    @Test func aCourseLookupPromotesTaggedRecipesToTheMainList() {
        let result = index.search("dessert")
        #expect(result.titleMatches.map(\.id) == [4, 3])
    }

    @Test func aTwoWordCourseKeepsItsFillerWord() {
        #expect(index.search("side dish").titleMatches.map(\.id) == [9])
    }

    @Test func shortPrefixesMatchWhileTyping() {
        let ids = Set(index.search("ch").titleMatches.map(\.id))
        #expect(ids.isSuperset(of: [1, 2, 4, 6, 7]))
    }

    @Test func aZeroHitQueryIsRescuedByTheWordModel() {
        let neighbors = StubNeighbors(table: ["zesty": [("garlic", 0.8)]])
        let result = index.search("zesty", neighbors: neighbors)
        #expect(result.titleMatches.isEmpty)
        #expect(result.usingMatches.map(\.id) == [9, 1])
    }

    @Test func plainIngredientWordsNeverTopUpWithLookalikes() {
        let neighbors = StubNeighbors(table: ["tomatoes": [("basil", 0.9)]])
        let result = index.search("tomatoes", neighbors: neighbors)
        #expect(Set((result.titleMatches + result.usingMatches).map(\.id)) == [6, 8])
    }

    @Test func catalogSuppliesFilterData() {
        #expect(index.categoryIDs(forRecipeIDs: [1, 2]) == [1: [10], 2: []])
        #expect(index.totalSeconds(forRecipeIDs: [1, 99]) == [1: 1800])
    }

    @Test func rowsCarryTheCardCookTime() {
        let row = index.search("peach").titleMatches.first
        #expect(row?.totalTimeDisplay == "1 hr")
    }
}
