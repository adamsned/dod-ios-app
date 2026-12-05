import XCTest

/// DUT-2950 — Cook Mode's step counter and Next Step control stay findable
/// whether the player panel is expanded or collapsed. Opens the corn recipe
/// (3 steps, the first feed card), reads "Step 1 of 3" off the counter,
/// collapses the controls with the grabber (what the 5 s idle auto-minimize
/// does), taps the collapsed Next Step and sees "Step 2 of 3", then exits.
@MainActor
final class CookModeStepCounterJourneyE2ETests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    func test_next_works_with_collapsed_controls() {
        app.launchForE2E()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 10), "tab bar should appear")

        let feedCards = app.buttons.matching(identifier: "dod.feed.card")
        XCTAssertTrue(feedCards.firstMatch.waitForExistence(timeout: 10), "feed cards should exist")
        feedCards.firstMatch.tap()
        let ingredients = app.staticTexts["Ingredients"]
        XCTAssertTrue(ingredients.waitForExistence(timeout: 15), "detail should open")

        let cookMode = app.buttons["recipe.cookMode.cta"]
        XCTAssertTrue(cookMode.waitForExistence(timeout: 5), "Cook Mode CTA should be visible")
        cookMode.tap()
        app.startCookingPastPepTalk()

        let counter = app.staticTexts["cook-mode-step-counter"]
        XCTAssertTrue(counter.waitForExistence(timeout: 5), "the step counter should show as text")
        XCTAssertEqual(counter.label, "Step 1 of 3", "the corn recipe opens on step 1 of 3")

        let grabber = app.buttons["cook-mode-controls-grabber"]
        XCTAssertTrue(grabber.waitForExistence(timeout: 3), "the controls grabber should exist")
        grabber.tap()

        let next = app.buttons["cook-mode-next"]
        XCTAssertTrue(next.waitForExistence(timeout: 3), "Next Step should exist with controls collapsed")
        next.tap()

        let stepTwo = app.staticTexts.matching(NSPredicate(format: "label == 'Step 2 of 3'")).firstMatch
        XCTAssertTrue(stepTwo.waitForExistence(timeout: 5), "Next Step should advance to 'Step 2 of 3'")

        let exit = app.buttons["cook-mode-close"]
        XCTAssertTrue(exit.waitForExistence(timeout: 3), "Exit Cook Mode should be present")
        exit.tap()
        XCTAssertTrue(ingredients.waitForExistence(timeout: 5), "exiting should return to the detail")
    }
}
