import XCTest

/// DUT-2352 — foldable (iPhone Duo) UI flow. autodev's foldable check runs this
/// class on a private iPhone Duo simulator. The unfolded Duo can show the
/// iPad-style sidebar instead of the bottom tab bar, so every helper here
/// detects the layout from the live UI rather than the device idiom.
final class FoldableFlowTests: XCTestCase {

    private var app: XCUIApplication!

    override func setUpWithError() throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchEnvironment["DOD_FORCE_NO_TELEMETRY_APPID"] = "1"
        app.launchEnvironment["DOD_SUPPRESS_ONBOARDING"] = "1"
        app.launchArguments.append("-DODUseInMemoryStore")
        app.launch()
    }

    // MARK: - Layout-agnostic navigation

    /// True when tabs are showing instead of the sidebar. iOS 27 shows the unfolded Duo's tabs as a floating strip that
    /// is not a tab bar element, so the short "Tools" tab button (the sidebar says "Cooking Tools") counts too.
    private var hasTabBar: Bool { app.tabBars.firstMatch.exists || app.buttons["Tools"].exists }

    /// Wait until the first screen is interactive on either layout (same probe
    /// as `SmokeTests.waitForAppReady`).
    @discardableResult
    private func waitForAppReady(timeout: TimeInterval = 12) -> Bool {
        func settingsVisible() -> Bool {
            app.buttons["feed-toolbar-settings"].exists
                || app.buttons["sidebar-settings-row"].exists
                || app.buttons["Settings"].exists
                || app.cells["Settings"].exists
                || app.staticTexts["Settings"].exists
        }
        let deadline = Date().addingTimeInterval(timeout)
        while !settingsVisible() && Date() < deadline {
            Thread.sleep(forTimeInterval: 0.25)
        }
        return settingsVisible()
    }

    /// Navigate to a top-level tab via the bottom tab bar when present, else
    /// via the sidebar row (button / cell / static text).
    private func goToTab(phoneLabel: String, padTitle: String) {
        if hasTabBar {
            tapFrontmost(matches(in: app.buttons, named: phoneLabel))
            return
        }
        // Row text and cells come before buttons: the DUT-2991 shortcut buttons carry the sidebar titles.
        for query in [app.staticTexts, app.cells, app.buttons] {
            let found = matches(in: query, named: padTitle)
            if found.firstMatch.waitForExistence(timeout: 6) {
                tapFrontmost(found)
                return
            }
        }
        XCTFail("Could not find sidebar row '\(padTitle)'")
    }

    private func matches(in query: XCUIElementQuery, named name: String) -> XCUIElementQuery {
        query.matching(NSPredicate(format: "identifier == %@ OR label == %@", name, name))
    }

    /// DUT-2991 added invisible ⌘1–⌘3 buttons behind the screen that share the tabs' names, so tap the
    /// last match the user can reach rather than the first one in the element tree.
    private func tapFrontmost(_ found: XCUIElementQuery) {
        let reachable = found.allElementsBoundByIndex.last(where: { $0.isHittable })
        (reachable ?? found.firstMatch).tap()
    }

    /// Open the Settings sheet: Feed header gear on the tab-bar layout, the
    /// sidebar Settings row otherwise.
    private func openSettings() {
        let identifier = hasTabBar ? "feed-toolbar-settings" : "sidebar-settings-row"
        let control = app.buttons[identifier]
        if control.waitForExistence(timeout: 6) {
            control.tap()
        } else {
            XCTFail("Could not find the Settings control '\(identifier)'")
        }
    }

    // MARK: - Tests

    func testMainDestinationsRenderOnFoldable() {
        XCTAssertTrue(waitForAppReady(timeout: 20), "App should be ready within 20 s")

        // Recipes (Feed) — default destination; header search button is the main element.
        goToTab(phoneLabel: "Recipes", padTitle: "Recipes & Articles")
        XCTAssertTrue(
            app.buttons["feed-open-search"].waitForExistence(timeout: 8),
            "Recipes should render its header search button"
        )

        // Saved — fresh in-memory store, so the empty state is the main element.
        goToTab(phoneLabel: "Saved", padTitle: "Saved")
        XCTAssertTrue(
            app.staticTexts["saved.emptyState"].firstMatch.waitForExistence(timeout: 6),
            "Saved should render its empty state"
        )

        // Tools — Cooking Tools hub keystone row.
        goToTab(phoneLabel: "Tools", padTitle: "Cooking Tools")
        XCTAssertTrue(
            app.buttons["hub-first-cookout"].waitForExistence(timeout: 8),
            "Cooking Tools hub should render its first row"
        )

        // Settings — open the sheet, assert its main content, then go back.
        // On the tab-bar layout the gear lives in the Feed header, so return to Recipes first.
        if hasTabBar {
            goToTab(phoneLabel: "Recipes", padTitle: "Recipes & Articles")
        }
        openSettings()
        // Use a more reliable approach for waiting for settings to load
        let profileButton = app.buttons["settings-link-profile"]
        XCTAssertTrue(profileButton.waitForExistence(timeout: 15), "Settings should render its Profile row")
        // Add an additional small delay to ensure UI is fully rendered before assertion
        Thread.sleep(forTimeInterval: 0.5)
        XCTAssertTrue(profileButton.exists, "Profile button should be visible")
        let done = app.buttons["settings-done"]
        XCTAssertTrue(done.waitForExistence(timeout: 6), "Settings should host a Done button")
        done.tap()
        XCTAssertTrue(
            done.waitForNonExistence(timeout: 6),
            "Tapping Done should dismiss Settings"
        )
    }
}