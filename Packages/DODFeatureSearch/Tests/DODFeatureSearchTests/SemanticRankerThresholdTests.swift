import DODDomain
import Foundation
import Testing

@testable import DODFeatureSearch

@Suite("SemanticRanker threshold and ties (DUT-1027)") struct SemanticRankerThresholdTests {
    private func item(_ id: Int, _ title: String) -> RecipeListItem {
        SemanticRankerFixtures.item(id, title)
    }

    @Test func lenientMinimumKeepsLowerScore() {
        let embedder = StubEmbedder(vectors: ["soup": [1, 0], "Stew": [0.7, 0.7]])
        let strict = SemanticRanker.rank(
            query: "soup",
            candidates: [item(1, "Stew")],
            embedder: embedder,
            minimumScore: 0.9
        )
        let lenient = SemanticRanker.rank(
            query: "soup",
            candidates: [item(1, "Stew")],
            embedder: embedder,
            minimumScore: 0.5
        )
        #expect(strict.isEmpty)
        #expect(lenient.map(\.id) == [1])
    }

    @Test func scoreEqualToMinimumIsKept() {
        let embedder = StubEmbedder(vectors: ["soup": [1, 0], "Alpha": [1, 0]])
        let ranked = SemanticRanker.rank(
            query: "soup",
            candidates: [item(1, "Alpha")],
            embedder: embedder,
            minimumScore: 1.0
        )
        #expect(ranked.map(\.id) == [1])
    }

    @Test func emptyQueryWithKnownItemIsEmpty() {
        let embedder = StubEmbedder(vectors: ["Alpha": [1, 0]])
        let ranked = SemanticRanker.rank(query: "", candidates: [item(1, "Alpha")], embedder: embedder)
        #expect(ranked.isEmpty)
    }

    @Test func mixedScoresSortWithStableTies() {
        let embedder = StubEmbedder(vectors: [
            "soup": [1, 0],
            "Mid": [0.8, 0.6],
            "Bbb": [1, 0],
            "Aaa": [1, 0],
        ])
        let ranked = SemanticRanker.rank(
            query: "soup",
            candidates: [item(1, "Mid"), item(2, "Bbb"), item(3, "Aaa")],
            embedder: embedder
        )
        #expect(ranked.map(\.id) == [2, 3, 1])
    }

    @Test func largePoolKeepsAllInOrder() {
        let embedder = StubEmbedder(vectors: ["soup": [1, 0], "Alpha": [1, 0]])
        let pool = (1...2_000).map { item($0, "Alpha") }
        let ranked = SemanticRanker.rank(query: "soup", candidates: pool, embedder: embedder)
        #expect(ranked.count == 2_000)
        #expect(ranked.first?.id == 1)
        #expect(ranked.last?.id == 2_000)
    }
}
