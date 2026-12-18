import Foundation
import Testing

@testable import DODFeatureFeed

@Suite("BuildWhatsNewNotes.parse") struct BuildWhatsNewParseTests {
    private func bytes(_ text: String) -> Data { Data(text.utf8) }

    @Test func normalList() {
        let result = BuildWhatsNewNotes.parse(bytes(#"["Faster feed","New timer"]"#))
        #expect(result == ["Faster feed", "New timer"])
    }

    @Test func emptyArray() {
        #expect(BuildWhatsNewNotes.parse(bytes("[]")).isEmpty)
    }

    @Test func nilAndEmptyData() {
        #expect(BuildWhatsNewNotes.parse(nil).isEmpty)
        #expect(BuildWhatsNewNotes.parse(Data()).isEmpty)
    }

    @Test func badJsonDoesNotCrash() {
        #expect(BuildWhatsNewNotes.parse(bytes("{not json")).isEmpty)
        #expect(BuildWhatsNewNotes.parse(bytes(#"{"a":1}"#)).isEmpty)
        #expect(BuildWhatsNewNotes.parse(bytes("[1,2]")).isEmpty)
    }

    @Test func dropsBlankAndTrims() {
        let result = BuildWhatsNewNotes.parse(bytes(#"["  Hi  ","","   "]"#))
        #expect(result == ["Hi"])
    }

    @Test func veryLongItemIsCapped() {
        let long = String(repeating: "a", count: 5000)
        let result = BuildWhatsNewNotes.parse(bytes("[\"\(long)\"]"))
        #expect(result.first?.count == BuildWhatsNewNotes.maxItemLength)
    }
}
