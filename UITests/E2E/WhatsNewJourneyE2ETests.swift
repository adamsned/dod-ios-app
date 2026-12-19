import XCTest

/// DUT-3097: the first launch of a new tester build shows that build's items in the What's New sheet.
@MainActor
final class WhatsNewJourneyE2ETests: XCTestCase {

    func test_new_build_shows_its_items() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchEnvironment["DOD_WHATS_NEW_JSON"] = #"["Faster recipe feed","New cook timer"]"#
        // The launch argument stands in for the build number stored by the previous install.
        app.launchForE2E(extraLaunchArguments: ["-whatsNew.lastSeenBuild", "previous-build"])

        let title = app.staticTexts["What's new in this build"]
        XCTAssertTrue(title.waitForExistence(timeout: 10), "the build's What's New sheet should appear")
        XCTAssertTrue(app.staticTexts["Faster recipe feed"].exists, "the first item should be listed")
        XCTAssertTrue(app.staticTexts["New cook timer"].exists, "the second item should be listed")

        app.buttons["Got it"].tap()
        XCTAssertTrue(title.waitForNonExistence(timeout: 5), "Got it should close the sheet")
    }
}
