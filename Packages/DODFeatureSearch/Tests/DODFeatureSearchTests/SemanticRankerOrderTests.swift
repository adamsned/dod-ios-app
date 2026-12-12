import DODDomain
import Foundation
import Testing

@testable import DODFeatureSearch

@Suite("SemanticRanker.rank order (DUT-1027)") struct SemanticRankerOrderTests {
    private func item(_ id: Int, _ title: String) -> RecipeListItem {
        SemanticRankerFixtures.item(id, title)
    }

    @Test func tiesKeepInputOrder() {
        let embedder = StubEmbedder(vectors: ["hearty": [1, 0], "Soup": [1, 0]])
        let ranked = SemanticRanker.rank(
            query: "hearty",
            candidates: [item(5, "Soup A"), item(2, "Soup B"), item(9, "Soup C")],
            embedder: embedder
        )
        #expect(ranked.map(\.id) == [5, 2, 9])
    }

    @Test func veryLongCandidateListKeepsAll() {
        let embedder = StubEmbedder(vectors: ["hearty": [1, 0], "Soup": [1, 0]])
        let candidates = (0..<5_000).map { item($0, "Soup \($0)") }
        let ranked = SemanticRanker.rank(query: "hearty", candidates: candidates, embedder: embedder)
        #expect(ranked.count == 5_000)
        #expect(ranked.first?.id == 0)
        #expect(ranked.last?.id == 4_999)
    }
}
