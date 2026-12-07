import XCTest
import SwiftUI
@testable import DODFeatureSaved

final class SavedOfflineSyncRowTests: XCTestCase {
    func testStatusLabelFormatting() {
        let status = OfflineSyncStatus(ready: 12, total: 14)
        XCTAssertEqual(status.label, "12 of 14 saved recipes ready offline")
    }

    func testDownloadButtonVisibility() {
        XCTAssertTrue(SavedOfflineSyncRow.showsDownloadAll(OfflineSyncStatus(ready: 3, total: 3)))
        XCTAssertFalse(SavedOfflineSyncRow.showsDownloadAll(OfflineSyncStatus(ready: 2, total: 3)))
    }
}