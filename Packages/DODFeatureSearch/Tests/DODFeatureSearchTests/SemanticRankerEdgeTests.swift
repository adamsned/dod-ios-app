import DODDomain
import Foundation
import Testing

@testable import DODFeatureSearch

@Suite("SemanticRanker.rank edges (DUT-1027)") struct SemanticRankerEdgeTests {
    private func item(_ id: Int, _ title: String) -> RecipeListItem {
        SemanticRankerFixtures.item(id, title)
    }

    @Test func emptyQueryReturnsEmpty() {
        let embedder = StubEmbedder(vectors: ["Soup": [1, 0]])
        let ranked = SemanticRanker.rank(query: "", candidates: [item(1, "Soup")], embedder: embedder)
        #expect(ranked.isEmpty)
    }

    @Test func emptyCandidatesReturnEmpty() {
        let embedder = StubEmbedder(vectors: ["hearty": [1, 0]])
        let ranked = SemanticRanker.rank(query: "hearty", candidates: [], embedder: embedder)
        #expect(ranked.isEmpty)
    }

    @Test func unembeddableQueryReturnsEmpty() {
        let embedder = StubEmbedder(vectors: ["Chicken Soup": [1, 0]])
        let ranked = SemanticRanker.rank(
            query: "",
            candidates: [item(1, "Chicken Soup")],
            embedder: StubEmbedder(vectors: [:])
        )
        #expect(ranked.isEmpty)
        #expect(embedder.vector(for: "Chicken Soup. x") != nil)
    }

    @Test func unembeddableCandidateIsSkipped() {
        let embedder = StubEmbedder(vectors: ["hearty": [1, 0], "Chicken Soup": [1, 0]])
        let ranked = SemanticRanker.rank(
            query: "hearty",
            candidates: [item(1, "Mystery"), item(2, "Chicken Soup")],
            embedder: embedder
        )
        #expect(ranked.map(\.id) == [2])
    }

    @Test func allBelowThresholdReturnsEmpty() {
        let embedder = StubEmbedder(vectors: ["hearty": [1, 0], "Chocolate Cake": [0, 1]])
        let ranked = SemanticRanker.rank(
            query: "hearty",
            candidates: [item(1, "Chocolate Cake")],
            embedder: embedder
        )
        #expect(ranked.isEmpty)
    }

    @Test func customMinimumScoreIsHonored() {
        let embedder = StubEmbedder(vectors: [
            "hearty": [1, 0],
            "Chicken Stew": [0.9, 0.1],
            "Chicken Soup": [0.7, 0.7],
        ])
        let ranked = SemanticRanker.rank(
            query: "hearty",
            candidates: [item(1, "Chicken Soup"), item(2, "Chicken Stew")],
            embedder: embedder,
            minimumScore: 0.9
        )
        #expect(ranked.map(\.id) == [2])
    }

    @Test func veryLongQueryStillRanks() {
        let longQuery = String(repeating: "a", count: 50_000)
        let embedder = StubEmbedder(vectors: ["aaaa": [1, 0], "Soup": [1, 0]])
        let ranked = SemanticRanker.rank(query: longQuery, candidates: [item(1, "Soup")], embedder: embedder)
        #expect(ranked.map(\.id) == [1])
    }
}
