import DODDomain
import Testing

@testable import DODFeatureSearch

@Suite("FakeSearchDependencies semanticRank (DUT-1831)")
struct FakeSearchDependenciesSemanticRankTests {
    @Test func unstubbedRankIsNilAndRecorded() async {
        let fake = FakeSearchDependencies()
        let ranked = await fake.semanticRank(query: "", candidates: [])
        #expect(ranked == nil)
        #expect(fake.semanticRankCalls == [""])
    }

    @Test func stubbedRankIsReturned() async {
        let fake = FakeSearchDependencies()
        fake.semanticRankResult = [SemanticRankerFixtures.item(7, "Stew")]
        let query = String(repeating: "a", count: 10_000)
        let ranked = await fake.semanticRank(query: query, candidates: [])
        #expect(ranked?.map(\.id) == [7])
        #expect(fake.semanticRankCalls == [query])
    }
}
