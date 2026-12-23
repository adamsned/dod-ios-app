import Foundation
import Testing

@testable import DODFeatureFeed

@Suite("CookJournal search active (DUT-3198)")
struct CookJournalSearchActiveTests {

    @Test func emptyQueryIsNotSearching() {
        #expect(!CookJournalView.isSearching(query: ""))
    }

    @Test func whitespaceQueryIsNotSearching() {
        #expect(!CookJournalView.isSearching(query: "  \n\t "))
    }

    @Test func textQueryIsSearching() {
        #expect(CookJournalView.isSearching(query: " pie "))
    }

    @Test func veryLongQueryIsSearching() {
        let longQuery = String(repeating: "peach ", count: 2_000)
        #expect(CookJournalView.isSearching(query: longQuery))
    }
}
