import XCTest

/// DUT-1027: a sentence with no keyword hit still surfaces the closest cached
/// recipe through the on-device semantic ranker. The E2E stub matches `?search=`
/// against titles only, so this sentence returns nothing by keyword.
@MainActor
final class SemanticSearchJourneyE2ETests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    func test_sentenceSearchFindsRecipe() {
        app.launchForE2E()
        // The Feed's first render fills the recipe cache the ranker reads.
        XCTAssertTrue(
            app.buttons.matching(identifier: "dod.feed.card").firstMatch.waitForExistence(timeout: 10),
            "feed should load before opening Search"
        )
        XCTAssertTrue(app.openSearchFromFeed(), "should open Search from the Feed header")

        let field = app.textFields["Search Recipes"]
        field.tap()
        field.typeText("sweet corn in garlic butter for a skillet side")

        let cornCard = app.descendants(matching: .any)
            .matching(
                NSPredicate(
                    format: "identifier == %@ AND label CONTAINS %@",
                    "dod.search.card",
                    "Garlic Butter Skillet Corn"
                )
            )
            .firstMatch
        XCTAssertTrue(
            cornCard.waitForExistence(timeout: 10),
            "the sentence search should show Garlic Butter Skillet Corn as a result"
        )
    }
}
