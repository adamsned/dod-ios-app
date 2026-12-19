import Testing

@testable import DODFeatureSearch

@Suite("NLSentenceEmbedder similarity (DUT-1027)") struct NLSentenceEmbedderSimilarityTests {
    @Test func relatedBeatsUnrelated() {
        let embedder = NLSentenceEmbedder()
        guard
            let soup = embedder.vector(for: "warm chicken soup for a cold night"),
            let stew = embedder.vector(for: "hearty chicken stew"),
            let cake = embedder.vector(for: "chocolate birthday cake")
        else { return }  // model unavailable on this host
        #expect(SemanticRanker.cosine(soup, stew) > SemanticRanker.cosine(soup, cake))
    }

    @Test func identicalTextScoresNearOne() {
        let embedder = NLSentenceEmbedder()
        guard let first = embedder.vector(for: "hearty chicken stew") else { return }
        #expect(SemanticRanker.cosine(first, first) > 0.99)
    }
}
