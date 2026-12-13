import Foundation
import Testing

@testable import DODFeatureFeed

@Suite("WhatsNewGate build") struct WhatsNewGateBuildTests {
    private func makeDefaults() throws -> (UserDefaults, String) {
        let name = "WhatsNewGateBuildTests-\(UUID().uuidString)"
        return (try #require(UserDefaults(suiteName: name)), name)
    }

    @Test func freshInstallShowsNothing() throws {
        let (defaults, name) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        #expect(WhatsNewGate.claimNewBuild(currentBuild: "10", defaults: defaults) == false)
    }

    @Test func newBuildClaimsOnce() throws {
        let (defaults, name) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        _ = WhatsNewGate.claimNewBuild(currentBuild: "10", defaults: defaults)
        #expect(WhatsNewGate.claimNewBuild(currentBuild: "11", defaults: defaults))
        #expect(WhatsNewGate.claimNewBuild(currentBuild: "11", defaults: defaults) == false)
    }

    @Test func emptyBuildStringIsHandled() throws {
        let (defaults, name) = try makeDefaults()
        defer { defaults.removePersistentDomain(forName: name) }
        _ = WhatsNewGate.claimNewBuild(currentBuild: "", defaults: defaults)
        #expect(WhatsNewGate.claimNewBuild(currentBuild: "1", defaults: defaults))
    }

    @Test func missingBuildKeyGivesZero() {
        guard let bundle = Bundle(path: NSTemporaryDirectory()) else {
            Issue.record("temporary directory is not a bundle")
            return
        }
        #expect(WhatsNewGate.currentBuild(bundle: bundle) == "0")
    }

    @Test func presentBuildKeyIsNotEmpty() {
        #expect(!WhatsNewGate.currentBuild(bundle: Bundle(for: BundleToken.self)).isEmpty)
    }

    @Test func buildKeyIsDistinctFromVersionKey() {
        #expect(WhatsNewGate.lastSeenBuildKey == "whatsNew.lastSeenBuild")
        #expect(WhatsNewGate.lastSeenBuildKey != WhatsNewGate.lastSeenKey)
    }
}

private final class BundleToken {}
