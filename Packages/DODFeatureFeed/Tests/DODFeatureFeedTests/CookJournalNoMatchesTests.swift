import Foundation
import Testing

@testable import DODFeatureFeed

@Suite("CookJournal no matches (DUT-3305)")
struct CookJournalNoMatchesTests {

    @Test func searchWithNoResultsShowsEmpty() {
        #expect(CookJournalView.showsNoMatches(query: "pie", matchCount: 0))
    }

    @Test func searchWithResultsHidesEmpty() {
        #expect(!CookJournalView.showsNoMatches(query: "pie", matchCount: 3))
    }

    @Test func blankQueryNeverShowsEmpty() {
        #expect(!CookJournalView.showsNoMatches(query: "", matchCount: 0))
        #expect(!CookJournalView.showsNoMatches(query: "  \n ", matchCount: 0))
    }

    @Test func veryLongQueryWithNoResultsShowsEmpty() {
        let longQuery = String(repeating: "peach ", count: 2_000)
        #expect(CookJournalView.showsNoMatches(query: longQuery, matchCount: 0))
    }
}
