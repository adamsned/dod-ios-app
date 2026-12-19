import Testing

@testable import DODFeatureSearch

@Suite("NLSentenceEmbedder (DUT-1027)") struct NLSentenceEmbedderTests {
    @Test func whitespaceTextHasNoVector() {
        #expect(NLSentenceEmbedder().vector(for: "   ") == nil)
    }

    @Test func emptyTextHasNoVector() {
        #expect(NLSentenceEmbedder().vector(for: "") == nil)
    }

    @Test func newlineOnlyTextHasNoVector() {
        #expect(NLSentenceEmbedder().vector(for: "\n\t \n") == nil)
    }

    @Test func longTextDoesNotCrash() {
        let longText = String(repeating: "warm chicken soup ", count: 2_000)
        let vector = NLSentenceEmbedder().vector(for: longText)
        if let vector { #expect(!vector.isEmpty) }
    }

    @Test func concurrentCallsReturnSameResult() async {
        let embedder = NLSentenceEmbedder()
        let expected = embedder.vector(for: "hearty chicken stew")
        await withTaskGroup(of: [Double]?.self) { group in
            for _ in 0..<50 {
                group.addTask { embedder.vector(for: "hearty chicken stew") }
            }
            for await vector in group {
                #expect(vector == expected)
            }
        }
    }

    @Test func vectorLengthIsStable() {
        let embedder = NLSentenceEmbedder()
        guard
            let first = embedder.vector(for: "hearty chicken stew"),
            let second = embedder.vector(for: "chocolate birthday cake")
        else { return }  // model unavailable on this host
        #expect(first.count == second.count)
    }
}
