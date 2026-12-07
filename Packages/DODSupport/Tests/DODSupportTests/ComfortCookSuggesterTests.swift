import Foundation
import Testing

@testable import DODSupport

/// L1 unit tests for `ComfortCookSuggester` (DUT-994 Comfort Cook, part 5/6).
@Suite("ComfortCookSuggester (DUT-994)") struct ComfortCookSuggesterTests {

    @Test func filtersByKeyword() {
        let recipes: [(id: Int, title: String)] = [
            (1, "Chicken Noodle Soup"),
            (2, "Grilled Steak"),
            (3, "Beef Stew"),
        ]
        #expect(ComfortCookSuggester.candidates(from: recipes) == [1, 3])
    }

    @Test func emptyInputHasNoCandidates() {
        #expect(ComfortCookSuggester.candidates(from: []).isEmpty)
    }

    @Test func matchIgnoresCase() {
        let recipes: [(id: Int, title: String)] = [(5, "BEEF CHILI")]
        #expect(ComfortCookSuggester.candidates(from: recipes) == [5])
    }

    @Test func keepsInputOrder() {
        let recipes: [(id: Int, title: String)] = [
            (9, "Chicken Pot Pie"),
            (4, "Lasagna"),
            (6, "Peach Cobbler"),
        ]
        #expect(ComfortCookSuggester.candidates(from: recipes) == [9, 4, 6])
    }

    @Test func veryLongTitleStillMatches() {
        let padding = String(repeating: "a", count: 10_000)
        let recipes: [(id: Int, title: String)] = [
            (7, padding + " casserole"),
            (8, padding),
        ]
        #expect(ComfortCookSuggester.candidates(from: recipes) == [7])
    }

    @Test func emptyTitleIsSkipped() {
        let recipes: [(id: Int, title: String)] = [(8, ""), (2, "Clam Chowder")]
        #expect(ComfortCookSuggester.candidates(from: recipes) == [2])
    }

    @Test func noMatchReturnsNil() {
        var rng: any RandomNumberGenerator = SystemRandomNumberGenerator()
        let recipes: [(id: Int, title: String)] = [(2, "Grilled Steak"), (4, "Caesar Salad")]
        #expect(ComfortCookSuggester.suggest(from: recipes, excluding: nil, using: &rng) == nil)
    }

    @Test func emptyRecipesReturnsNil() {
        var rng: any RandomNumberGenerator = SystemRandomNumberGenerator()
        #expect(ComfortCookSuggester.suggest(from: [], excluding: 1, using: &rng) == nil)
    }

    @Test func avoidsRepeat() {
        var rng: any RandomNumberGenerator = SystemRandomNumberGenerator()
        let recipes: [(id: Int, title: String)] = [
            (1, "Chicken Noodle Soup"),
            (2, "Grilled Steak"),
            (3, "Beef Stew"),
        ]
        for _ in 0..<50 {
            #expect(ComfortCookSuggester.suggest(from: recipes, excluding: 1, using: &rng) == 3)
        }
    }

    @Test func singleCandidateMayRepeat() {
        var rng: any RandomNumberGenerator = SystemRandomNumberGenerator()
        let recipes: [(id: Int, title: String)] = [(1, "Pot Roast"), (2, "Grilled Steak")]
        #expect(ComfortCookSuggester.suggest(from: recipes, excluding: 1, using: &rng) == 1)
    }

    @Test func suggestionIsAComfortCandidate() throws {
        var rng: any RandomNumberGenerator = SystemRandomNumberGenerator()
        let recipes: [(id: Int, title: String)] = [
            (10, "Mac and Cheese"),
            (20, "Grilled Steak"),
            (30, "Veggie Lasagna"),
        ]
        let pick = try #require(ComfortCookSuggester.suggest(from: recipes, excluding: nil, using: &rng))
        #expect([10, 30].contains(pick))
    }
}
