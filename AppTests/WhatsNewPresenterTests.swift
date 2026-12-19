import DODFeatureFeed
import XCTest

@testable import DODApp

final class WhatsNewPresenterTests: XCTestCase {
    func testBuildNotesShowOnceOnNewBuild() throws {
        let name = "WhatsNewPresenterTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let pending = { (build: String, items: [String]) in
            BuildWhatsNewNotes.pendingRelease(version: "2.1", build: build, defaults: defaults, items: items)
        }

        WhatsNewGate.baselineIfNeeded(currentVersion: "2.0", defaults: defaults)
        XCTAssertNil(pending("1", ["New timer"]))
        XCTAssertEqual(pending("2", ["New timer"])?.bullets, ["New timer"])
        WhatsNewGate.markSeen("2.1", defaults: defaults)
        XCTAssertFalse(
            WhatsNewGate.shouldPresent(
                currentVersion: "2.1",
                lastSeenVersion: WhatsNewGate.lastSeen(defaults: defaults)
            )
        )
        XCTAssertNil(pending("2", ["New timer"]))
        XCTAssertNil(pending("3", []))
    }

    func testBuildNotesHandleBadAndLongData() throws {
        let name = "WhatsNewPresenterTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let pending = { (build: String, data: Data?) in
            BuildWhatsNewNotes.pendingRelease(
                version: "2.1",
                build: build,
                defaults: defaults,
                items: BuildWhatsNewNotes.parse(data)
            )
        }
        let long = String(repeating: "a", count: 5_000)

        XCTAssertNil(pending("1", nil))
        XCTAssertNil(pending("2", nil))
        XCTAssertNil(pending("3", Data("not json".utf8)))
        XCTAssertEqual(pending("4", Data("[\"\(long)\"]".utf8))?.bullets.first?.count, 140)
    }
    func testPresentsExactlyOnceAfterUpdate() throws {
        let name = "WhatsNewPresenterTests-\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }

        WhatsNewGate.baselineIfNeeded(currentVersion: "2.0", defaults: defaults)
        XCTAssertTrue(
            WhatsNewGate.shouldPresent(
                currentVersion: "2.1",
                lastSeenVersion: WhatsNewGate.lastSeen(defaults: defaults)
            )
        )
        WhatsNewGate.markSeen("2.1", defaults: defaults)
        XCTAssertFalse(
            WhatsNewGate.shouldPresent(
                currentVersion: "2.1",
                lastSeenVersion: WhatsNewGate.lastSeen(defaults: defaults)
            )
        )
    }
}
