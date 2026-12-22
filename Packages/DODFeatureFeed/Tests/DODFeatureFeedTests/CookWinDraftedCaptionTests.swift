import DODSupport
import Foundation
import XCTest

@testable import DODFeatureFeed

@MainActor
final class CookWinDraftedCaptionTests: XCTestCase {
    private let entry = CookLogEntry(id: UUID(), recipeID: 1, recipeTitle: "Peach Cobbler", cookedAt: Date())

    func testDraftedCaptionIsSharedAndBlankFallsBack() {
        let shared = CookJournalEntryView.shareCaption(drafted: "First cobbler!", entry: entry, fallback: "stock")
        XCTAssertTrue(shared.hasPrefix("First cobbler!\n— Peach Cobbler"))
        XCTAssertEqual(CookJournalEntryView.shareCaption(drafted: "  ", entry: entry, fallback: "stock"), "stock")
        XCTAssertEqual(CookJournalEntryView.shareCaption(drafted: nil, entry: entry, fallback: "stock"), "stock")
    }
}
