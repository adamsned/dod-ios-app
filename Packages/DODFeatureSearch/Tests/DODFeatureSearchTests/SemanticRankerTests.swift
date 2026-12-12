import DODDomain
import Foundation
import Testing

@testable import DODFeatureSearch

@Suite("SemanticRanker.rank (DUT-1027)") struct SemanticRankerTests {
    private func item(_ id: Int, _ title: String) -> RecipeListItem {
        SemanticRankerFixtures.item(id, title)
    }

    @Test func ranksBestMatchFirstAndDropsLowScores() {
        let embedder = StubEmbedder(vectors: [
            "hearty chicken": [1, 0],
            "Chicken Stew": [0.9, 0.1],
            "Chocolate Cake": [0, 1],
            "Chicken Soup": [0.7, 0.7],
        ])
        let ranked = SemanticRanker.rank(
            query: "hearty chicken",
            candidates: [item(1, "Chocolate Cake"), item(2, "Chicken Soup"), item(3, "Chicken Stew")],
            embedder: embedder
        )
        #expect(ranked.map(\.id) == [3, 2])
    }
}
