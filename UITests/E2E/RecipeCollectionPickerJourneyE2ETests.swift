import XCTest

/// DUT-3319: creating a collection from the recipe page picker shows the new
/// collection in the sheet, clears the name field and shows no failure text.
@MainActor
final class RecipeCollectionPickerJourneyE2ETests: XCTestCase {

    func test_create_collection_from_picker_shows_it_in_the_list() {
        continueAfterFailure = false
        let app = XCUIApplication()
        app.launchForE2E()
        app.dismissFirstCookoutCalloutIfShown()

        let feedCard = app.buttons.matching(identifier: "dod.feed.card").element(boundBy: 1)
        XCTAssertTrue(feedCard.waitForExistence(timeout: 10), "feed cards should exist")
        feedCard.tap()

        let save = app.buttons["dod.detail.save"]
        XCTAssertTrue(save.waitForExistence(timeout: 10), "the bookmark should exist")
        save.press(forDuration: 1.2)

        let nameField = app.textFields["dod.detail.addToCollection.newName"]
        XCTAssertTrue(nameField.waitForExistence(timeout: 10), "the picker should open")
        nameField.tap()
        nameField.typeText("Camping")
        app.buttons["dod.detail.addToCollection.create"].tap()

        let row = app.buttons.matching(identifier: "dod.detail.addToCollection.membershipRow")
            .containing(NSPredicate(format: "label CONTAINS 'Camping'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10), "the new collection should be listed")
        XCTAssertFalse(
            app.staticTexts["Couldn't create the collection. Try again."].exists,
            "no failure text on success"
        )
        XCTAssertNotEqual(nameField.value as? String, "Camping", "the name field should be cleared")
    }
}
