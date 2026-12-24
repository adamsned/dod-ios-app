import Foundation
import Testing

@testable import DODFeatureRecipeDetail

struct CookModeJournalLogSheetTests {

    private struct DiskFull: Error {}

    @Test func noPhotoSucceedsWithNilID() throws {
        var wrote = false
        let result = CookModeJournalLogSheet.persistPhoto(nil) { _ in
            wrote = true
            return "unused"
        }
        let id = try result.get()
        #expect(id == nil)
        #expect(!wrote)
    }

    @Test func workingStoreReturnsID() throws {
        let result = CookModeJournalLogSheet.persistPhoto(Data([1, 2, 3])) { _ in "photo-1.jpg" }
        let id = try result.get()
        #expect(id == "photo-1.jpg")
    }

    @Test func throwingStoreReportsFailure() {
        let result = CookModeJournalLogSheet.persistPhoto(Data([1, 2, 3])) { _ in throw DiskFull() }
        switch result {
        case .success:
            Issue.record("expected failure")
        case .failure(let error):
            #expect(error is DiskFull)
        }
    }

    @Test func emptyDataStillGoesToStore() throws {
        var received: Data?
        let result = CookModeJournalLogSheet.persistPhoto(Data()) { data in
            received = data
            return "empty.jpg"
        }
        let id = try result.get()
        #expect(id == "empty.jpg")
        #expect(received == Data())
    }

    @Test func veryLargeDataIsPassedThrough() throws {
        let big = Data(count: 5_000_000)
        var size = 0
        let result = CookModeJournalLogSheet.persistPhoto(big) { data in
            size = data.count
            return "big.jpg"
        }
        _ = try result.get()
        #expect(size == 5_000_000)
    }
}
