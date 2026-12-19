import XCTest

/// DUT-131 — with "Keep saved recipes available offline" on, saving a recipe
/// from detail also downloads it.
@MainActor
final class OfflineAutoDownloadJourneyE2ETests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    func test_saving_downloads_when_opted_in() {
        app.launchForE2E(extraLaunchArguments: ["-dod.offline.keepSavedRecipes.v1", "YES"])
        let feedCards = app.buttons.matching(identifier: "dod.feed.card")
        XCTAssertTrue(feedCards.firstMatch.waitForExistence(timeout: 10), "feed cards should exist")
        app.dismissFirstCookoutCalloutIfShown()
        feedCards.firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Ingredients"].waitForExistence(timeout: 15), "detail should open")

        let download = app.buttons["dod.detail.download"]
        XCTAssertTrue(download.waitForExistence(timeout: 5), "Download button should be visible")
        XCTAssertEqual(download.label, "Download for offline use")

        app.buttons["dod.detail.save"].tap()

        let downloaded = XCTNSPredicateExpectation(
            predicate: NSPredicate(format: "label == 'Remove download'"),
            object: download
        )
        XCTAssertEqual(
            XCTWaiter().wait(for: [downloaded], timeout: 10),
            .completed,
            "saving should also download the recipe"
        )
        XCTAssertEqual(app.buttons["dod.detail.save"].label, "Unsave recipe")
    }
}
