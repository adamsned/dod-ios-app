import Foundation
import Testing

@testable import DODFeatureFeed

@Suite("WhatsNewGate build") struct WhatsNewGateBuildTests {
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
