import XCTest

/// DUT-3194 — Shopping List "Clear Checked": build a list, check a row, clear
/// the checked rows, and the checked row is gone while the toolbar item hides.
final class ShoppingListClearCheckedJourneyE2ETests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
    }

    func test_clear_checked_removes_checked_rows() {
        app.launchForE2E()
        let tabBar = app.tabBars.firstMatch
        XCTAssertTrue(tabBar.waitForExistence(timeout: 10), "tab bar should appear")

        // Save the first recipe, then build a list from it via the Tools hub.
        let card = app.buttons.matching(identifier: "dod.feed.card").firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 10), "feed cards should exist")
        card.tap()
        let save = app.buttons["Save recipe"]
        XCTAssertTrue(save.waitForExistence(timeout: 15), "Save affordance should be visible")
        save.tap()
        XCTAssertTrue(app.buttons["Unsave recipe"].waitForExistence(timeout: 8), "Save should flip to Unsave")

        tabBar.buttons["Tools"].tap()
        let hubCard = app.buttons["hub-shopping-list"]
        XCTAssertTrue(hubCard.waitForExistence(timeout: 8), "hub should offer the Shopping List")
        hubCard.tap()
        let openBuilder = app.buttons["shopping-list-build"]
        XCTAssertTrue(openBuilder.waitForExistence(timeout: 8), "empty list should offer Build List")
        openBuilder.tap()
        let buildButton = app.buttons["shopping-builder-build"]
        XCTAssertTrue(buildButton.waitForExistence(timeout: 8), "builder sheet should appear")
        let builderRow = app.descendants(matching: .any)
            .matching(identifier: "shopping-builder-row").firstMatch
        XCTAssertTrue(builderRow.waitForExistence(timeout: 8), "builder should list the saved recipe")
        builderRow.tap()
        buildButton.tap()

        // Nothing checked yet: no Clear Checked item. Then check the first row.
        let toggles = app.descendants(matching: .any).matching(identifier: "shopping-list-row-toggle")
        XCTAssertTrue(toggles.firstMatch.waitForExistence(timeout: 10), "the list should show ingredient rows")
        let before = toggles.count
        let clearChecked = app.buttons["shopping-list-clear-checked"]
        XCTAssertFalse(clearChecked.exists, "Clear Checked is hidden while nothing is checked")
        toggles.firstMatch.tap()

        // Clear Checked appears; confirm; the checked row leaves the list.
        XCTAssertTrue(clearChecked.waitForExistence(timeout: 5), "Clear Checked should appear once a row is checked")
        clearChecked.tap()
        let confirm = app.buttons["shopping-list-clear-checked-confirm"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5), "a confirmation should be offered")
        confirm.tap()

        let gone = NSPredicate { _, _ in toggles.count < before }
        wait(for: [expectation(for: gone, evaluatedWith: nil)], timeout: 8)
        XCTAssertLessThan(toggles.count, before, "the checked row should be removed from the list")
        XCTAssertFalse(clearChecked.exists, "Clear Checked hides again once nothing is checked")
    }
}
