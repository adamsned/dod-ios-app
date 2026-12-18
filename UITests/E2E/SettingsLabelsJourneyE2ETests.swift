import XCTest

/// DUT-1681: the converted Settings labels resolve through the package String
/// Catalog, so the user reads real text on each control.
@MainActor
final class SettingsLabelsJourneyE2ETests: XCTestCase {

    func test_settings_shows_localized_labels() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchForE2E()

        let gear = app.buttons["feed-toolbar-settings"]
        XCTAssertTrue(gear.waitForExistence(timeout: 10), "the Settings gear should appear")
        gear.tap()

        let recipes = app.switches["settings-toggle-notifications"]
        reveal(recipes, in: app)
        XCTAssertEqual(recipes.label, "When New Recipes Drop")

        let articles = app.switches["settings-toggle-article-notifications"]
        reveal(articles, in: app)
        XCTAssertEqual(articles.label, "When a New Article Drops")

        let telemetry = app.switches["settings-toggle-telemetry"]
        reveal(telemetry, in: app)
        XCTAssertEqual(telemetry.label, "Share Anonymous Usage Data")

        let clearCache = app.buttons["settings-button-clear-cache"]
        reveal(clearCache, in: app)
        XCTAssertEqual(clearCache.label, "Clear Cached Recipe Images")
    }

    /// Swipes the Settings form up until the lazily built row exists.
    private func reveal(_ element: XCUIElement, in app: XCUIApplication) {
        for _ in 0..<8 where !element.waitForExistence(timeout: 1) {
            app.swipeUp()
        }
        XCTAssertTrue(element.exists, "the Settings row should be reachable")
    }
}
