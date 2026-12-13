import Foundation
import Testing

@testable import DODFeatureFeed

@Suite("BuildWhatsNewNotes.pendingRelease") struct BuildWhatsNewPendingTests {
    private func makeDefaults() throws -> (UserDefaults, String) {
        let name = "BuildWhatsNewPendingTests-\(UUID().uuidString)"
        return (try #require(UserDefaults(suiteName: name)), name)
    }

    @Test func freshInstallShowsNothing() throws {
        let (defaults, name) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        let result = BuildWhatsNewNotes.pendingRelease(
            version: "2.0",
            build: "5",
            defaults: defaults,
            items: ["A"]
        )
        #expect(result == nil)
    }

    @Test func newBuildShowsItemsOnce() throws {
        let (defaults, name) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        _ = WhatsNewGate.claimNewBuild(currentBuild: "5", defaults: defaults)
        let first = BuildWhatsNewNotes.pendingRelease(
            version: "2.0",
            build: "6",
            defaults: defaults,
            items: ["A"]
        )
        let second = BuildWhatsNewNotes.pendingRelease(
            version: "2.0",
            build: "6",
            defaults: defaults,
            items: ["A"]
        )
        #expect(first?.bullets == ["A"])
        #expect(second == nil)
    }

    @Test func newBuildWithNoItemsShowsNothing() throws {
        let (defaults, name) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        _ = WhatsNewGate.claimNewBuild(currentBuild: "5", defaults: defaults)
        let result = BuildWhatsNewNotes.pendingRelease(
            version: "2.0",
            build: "6",
            defaults: defaults,
            items: []
        )
        #expect(result == nil)
    }
}
