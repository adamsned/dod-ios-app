import Testing

@testable import DODFeatureFeed

@Suite("Help page (DUT-3316)") struct HelpViewTests {

    @Test func everyTopicHasUniqueTitleAndLines() {
        let titles = HelpView.topics.map(\.title)
        #expect(Set(titles).count == titles.count)
        #expect(!titles.isEmpty)
        #expect(HelpView.topics.allSatisfy { !$0.lines.isEmpty && Set($0.lines).count == $0.lines.count })
    }
}
