import Testing

@testable import DODFeatureFeed

@Suite("BuildWhatsNewNotes.release") struct BuildWhatsNewReleaseTests {
    @Test func emptyItemsGiveNil() {
        #expect(BuildWhatsNewNotes.release(version: "2.0", items: []) == nil)
    }

    @Test func itemsBecomeBullets() {
        let result = BuildWhatsNewNotes.release(version: "2.0", items: ["A", "B"])
        #expect(result?.bullets == ["A", "B"])
        #expect(result?.version == "2.0")
    }

    @Test func veryLongListIsKept() {
        let items = (0..<200).map { "Item \($0)" }
        #expect(BuildWhatsNewNotes.release(version: "2.0", items: items)?.bullets.count == 200)
    }
}
