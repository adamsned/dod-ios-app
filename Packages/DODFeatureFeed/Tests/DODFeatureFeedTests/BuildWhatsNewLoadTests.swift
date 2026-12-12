import Foundation
import Testing

@testable import DODFeatureFeed

@Suite("BuildWhatsNewNotes.load") struct BuildWhatsNewLoadTests {
    @Test func missingFileGivesEmpty() {
        let result = BuildWhatsNewNotes.load(bundle: .main, environment: [:])
        #expect(result.isEmpty)
    }

    @Test func envOverrideIsParsed() {
        let env = [BuildWhatsNewNotes.overrideKey: #"["One","Two"]"#]
        #expect(BuildWhatsNewNotes.load(environment: env) == ["One", "Two"])
    }

    @Test func envOverrideBadJsonGivesEmpty() {
        let env = [BuildWhatsNewNotes.overrideKey: "oops"]
        #expect(BuildWhatsNewNotes.load(environment: env).isEmpty)
    }

    @Test func envOverrideEmptyStringGivesEmpty() {
        let env = [BuildWhatsNewNotes.overrideKey: ""]
        #expect(BuildWhatsNewNotes.load(environment: env).isEmpty)
    }
}
