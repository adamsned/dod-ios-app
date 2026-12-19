import DODDomain
import Foundation
import Testing

@testable import DODFeatureSearch

/// DUT-3101 — the meaning pass: described needs, cook-time caps, exclusions.
@Suite("SearchCatalogIndex meaning search") struct SearchCatalogMeaningTests {

    let index = SearchCatalogFixtures.index

    @Test func aDescribedNeedFindsTheTaggedCourse() {
        let result = index.search("something sweet for dessert")
        #expect(result.isMeaningBased)
        #expect(result.usingMatches.isEmpty)
        #expect(Set(result.titleMatches.prefix(2).map(\.id)) == [3, 4])
    }

    @Test func withoutExcludesByTitleOrIngredient() {
        #expect(index.search("chicken without rice").titleMatches.map(\.id) == [1, 7])
    }

    @Test func aCookTimeCapIsAHardFilter() {
        #expect(index.search("chicken under 40 minutes").titleMatches.map(\.id) == [1])
    }

    @Test func somethingQuickRanksByCookTime() {
        let ids = index.search("something quick").titleMatches.map(\.id)
        #expect(Array(ids.prefix(4)) == [1, 4, 8, 9])
        #expect(Array(ids.dropFirst(4)) == [5, 10])
    }

    @Test func aCuedPlainQueryTopsUpFromTheLexicon() {
        // "spicy" is in no title; the lexicon widens it to jalapeño.
        let result = index.search("spicy")
        #expect(result.isMeaningBased == false)
        #expect(result.usingMatches.map(\.id).contains(5))
    }
}

/// DUT-3101 — reading a typed query into words, a time cap and exclusions.
@Suite("SearchQueryIntent") struct SearchQueryIntentTests {

    @Test func readsCookTimeCaps() {
        #expect(SearchQueryIntent("dinner under 30 minutes").maxMinutes == 30)
        #expect(SearchQueryIntent("chicken in an hour").maxMinutes == 60)
        #expect(SearchQueryIntent("less than 2 hours").maxMinutes == 120)
        #expect(SearchQueryIntent("ready in 45 min").maxMinutes == 45)
        #expect(SearchQueryIntent("a minute steak").maxMinutes == nil)
    }

    @Test func dropsFillerAndTimeWords() {
        #expect(SearchQueryIntent("something for dinner under 30 minutes").tokens == ["dinner"])
    }

    @Test func readsExclusions() {
        let intent = SearchQueryIntent("chili without beans")
        #expect(intent.tokens == ["chili"])
        #expect(intent.excluded == ["beans"])
    }

    @Test func noBakeIsAStyleNotAnExclusion() {
        let intent = SearchQueryIntent("no bake cookies")
        #expect(intent.tokens == ["no bake", "cookies"])
        #expect(intent.excluded.isEmpty)
    }

    @Test func quickWordsAreASoftCue() {
        let intent = SearchQueryIntent("easy weeknight pasta")
        #expect(intent.prefersQuick)
        #expect(intent.tokens == ["pasta"])
        #expect(intent.isDescriptive)
    }
}
