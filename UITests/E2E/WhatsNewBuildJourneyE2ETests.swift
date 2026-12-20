import XCTest

/// DUT-3037 — a new tester build shows its "What's New" items once, on first launch.
final class WhatsNewBuildJourneyE2ETests: XCTestCase {
    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    func test_new_build_shows_its_items_in_sheet() {
        let app = XCUIApplication()
        app.launchEnvironment["DOD_WHATS_NEW_JSON"] = #"["Added the build notes sheet"]"#
        app.launchForE2E(extraLaunchArguments: ["-whatsNew.lastSeenBuild", "0"])

        // The identifier sits on a ScrollView, so match any element type.
        let sheet = app.descendants(matching: .any)["whats-new-sheet"].firstMatch
        XCTAssertTrue(sheet.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Added the build notes sheet"].waitForExistence(timeout: 5))

        let gotIt = app.buttons["whats-new-got-it"]
        XCTAssertTrue(gotIt.exists)
        gotIt.tap()
        XCTAssertTrue(sheet.waitForNonExistence(timeout: 5))
    }
}
