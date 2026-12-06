import XCTest

/// DUT-2965 — a recipe that lists equipment opens the Gear Check sheet before
/// Cook Mode (DUT-984), the path the live-feed smoke test takes. Opens Peach
/// Dump Cake (its fixture card lists a 12-inch Dutch oven and a lid lifter),
/// sees "0 of 2 ready", taps Start Cooking, lands on "Step 1 of 3", and exits.
@MainActor
final class GearCheckCookModeJourneyE2ETests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    func test_gear_check_start_opens_cook_mode() {
        app.launchForE2E()
        XCTAssertTrue(app.tabBars.firstMatch.waitForExistence(timeout: 10), "tab bar should appear")
        app.dismissFirstCookoutCalloutIfShown()

        let peachCard = app.buttons.matching(identifier: "dod.feed.card")
            .matching(NSPredicate(format: "label CONTAINS 'Peach Dump Cake'")).firstMatch
        var swipes = 0
        while !peachCard.waitForExistence(timeout: 3) && swipes < 3 {
            app.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(peachCard.exists, "the Peach Dump Cake card should be in the feed")
        peachCard.tap()
        let ingredients = app.staticTexts["Ingredients"]
        XCTAssertTrue(ingredients.waitForExistence(timeout: 15), "detail should open")

        let cookMode = app.buttons["recipe.cookMode.cta"]
        XCTAssertTrue(cookMode.waitForExistence(timeout: 5), "Cook Mode CTA should be visible")
        cookMode.tap()

        XCTAssertTrue(app.navigationBars["Gear Check"].waitForExistence(timeout: 5), "Gear Check should open")
        let readyHeader = app.staticTexts.matching(NSPredicate(format: "label CONTAINS[c] 'of 2 ready'")).firstMatch
        XCTAssertTrue(readyHeader.waitForExistence(timeout: 3), "Gear Check should list the recipe's 2 items")
        let start = app.buttons["gear-check-start"]
        XCTAssertTrue(start.waitForExistence(timeout: 3), "Gear Check should offer Start Cooking")
        start.tap()

        let counter = app.staticTexts["cook-mode-step-counter"]
        XCTAssertTrue(counter.waitForExistence(timeout: 5), "Start Cooking should open Cook Mode")
        XCTAssertEqual(counter.label, "Step 1 of 3", "Peach Dump Cake opens on step 1 of 3")

        let exit = app.buttons["cook-mode-close"]
        XCTAssertTrue(exit.waitForExistence(timeout: 3), "Exit Cook Mode should be present")
        exit.tap()
        XCTAssertTrue(ingredients.waitForExistence(timeout: 5), "exiting should return to the detail")
    }
}
