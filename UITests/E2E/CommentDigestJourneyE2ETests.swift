import XCTest

/// DUT-1916: the community wisdom digest appears above the comment thread.
@MainActor
final class CommentDigestJourneyE2ETests: XCTestCase {

    func test_digest_card_shows_reader_tips() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchForE2E(extraLaunchArguments: ["-DODFakeIntelligence"])
        app.dismissFirstCookoutCalloutIfShown()

        // The corn recipe is the first feed card and the only one with comments.
        let feedCard = app.buttons.matching(identifier: "dod.feed.card").firstMatch
        XCTAssertTrue(feedCard.waitForExistence(timeout: 10), "feed cards should exist")
        feedCard.tap()
        XCTAssertTrue(app.staticTexts["Ingredients"].waitForExistence(timeout: 10), "detail should open")

        let summary = app.staticTexts["Readers love it and say to watch the heat."]
        for _ in 0..<10 where !summary.exists {
            app.swipeUp()
        }
        XCTAssertTrue(summary.waitForExistence(timeout: 5), "the digest summary should show")
        XCTAssertTrue(app.staticTexts["What readers say"].exists, "the card should have its heading")
        XCTAssertTrue(app.staticTexts["• Brine it an extra hour."].exists, "the tip should show")
        XCTAssertTrue(app.staticTexts["• Coals run hot in this one."].exists, "the gotcha should show")
    }
}
