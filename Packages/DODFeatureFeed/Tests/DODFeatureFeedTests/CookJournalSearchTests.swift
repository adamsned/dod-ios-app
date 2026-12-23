import DODSupport
import Foundation
import Testing

@testable import DODFeatureFeed

@Suite("CookJournal search (DUT-3198)")
struct CookJournalSearchTests {

    private func entry(_ title: String, note: String? = nil) -> CookLogEntry {
        CookLogEntry(
            id: UUID(),
            recipeID: 1,
            recipeTitle: title,
            cookedAt: Date(timeIntervalSince1970: 0),
            note: note
        )
    }

    @Test func blankQueryReturnsAll() {
        let cooks = [entry("Peach Cobbler"), entry("Bread")]
        #expect(CookJournalView.matching(cooks, query: "") == cooks)
        #expect(CookJournalView.matching(cooks, query: "   ") == cooks)
    }

    @Test func titleMatchIgnoresCase() {
        let cobbler = entry("Peach Cobbler")
        let result = CookJournalView.matching([cobbler, entry("Bread")], query: "  cobbler ")
        #expect(result == [cobbler])
    }

    @Test func titleMatchIgnoresAccents() {
        let brulee = entry("Crème Brûlée")
        let result = CookJournalView.matching([brulee, entry("Bread")], query: "creme brulee")
        #expect(result == [brulee])
    }

    @Test func noteMatchIsFound() {
        let noted = entry("Bread", note: "Used less salt next time")
        let result = CookJournalView.matching([noted, entry("Cake")], query: "SALT")
        #expect(result == [noted])
    }

    @Test func nilNoteDoesNotMatchOrCrash() {
        let plain = entry("Bread", note: nil)
        #expect(CookJournalView.matching([plain], query: "salt").isEmpty)
    }

    @Test func noMatchReturnsEmpty() {
        let cooks = [entry("Bread", note: "crusty"), entry("Cake")]
        #expect(CookJournalView.matching(cooks, query: "lasagna").isEmpty)
    }

    @Test func orderIsKept() {
        let first = entry("Apple Pie")
        let second = entry("Pie Crust")
        let result = CookJournalView.matching([first, entry("Bread"), second], query: "pie")
        #expect(result == [first, second])
    }

    @Test func veryLongQueryMatchesNothing() {
        let longQuery = String(repeating: "peach ", count: 2_000)
        #expect(CookJournalView.matching([entry("Peach Cobbler")], query: longQuery).isEmpty)
    }
}
