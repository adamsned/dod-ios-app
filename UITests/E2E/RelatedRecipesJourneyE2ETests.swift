import XCTest

/// DUT-1680: the related strip's header and card label resolve through the
/// package String Catalog, so the user sees real text rather than a broken key.
@MainActor
final class RelatedRecipesJourneyE2ETests: XCTestCase {

    func test_related_strip_shows_localized_text() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchForE2E()
        app.dismissFirstCookoutCalloutIfShown()

        // Feed card index 1 is the lasagna, whose one sibling is the peach dump cake.
        let feedCard = app.buttons.matching(identifier: "dod.feed.card").element(boundBy: 1)
        XCTAssertTrue(feedCard.waitForExistence(timeout: 10), "feed cards should exist")
        feedCard.tap()
        XCTAssertTrue(app.staticTexts["Ingredients"].waitForExistence(timeout: 10), "detail should open")

        // The strip hydrates on the warm-cache re-open, so pop and open again.
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(feedCard.waitForExistence(timeout: 10), "feed should return")
        feedCard.tap()
        XCTAssertTrue(app.staticTexts["Ingredients"].waitForExistence(timeout: 10), "detail should re-open")

        let relatedCard = app.descendants(matching: .any)
            .matching(identifier: "dod.related.card").firstMatch
        for _ in 0..<10 where !relatedCard.exists {
            app.swipeUp()
        }
        XCTAssertTrue(relatedCard.waitForExistence(timeout: 5), "the related card should render")
        XCTAssertTrue(app.staticTexts["Related Recipes"].exists, "the header should read Related Recipes")
        XCTAssertEqual(relatedCard.label, "Peach Dump Cake, recipe")
    }
}
