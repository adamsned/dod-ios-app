import Testing

@testable import DODFeatureSaved

@Suite("SavedSort (DUT-3197)") struct SavedSortTests {

    @Test func titlesMatchTheMenuCopy() {
        #expect(SavedSort.recent.title == "Recently Saved")
        #expect(SavedSort.alphabetical.title == "A–Z")
    }

    @Test func allCasesListsRecentFirst() {
        #expect(SavedSort.allCases == [.recent, .alphabetical])
    }

    @Test func rawValuesRoundTripAndRejectUnknown() {
        for sort in SavedSort.allCases {
            #expect(SavedSort(rawValue: sort.rawValue) == sort)
        }
        #expect(SavedSort(rawValue: "") == nil)
        #expect(SavedSort(rawValue: "bogus") == nil)
    }
}
