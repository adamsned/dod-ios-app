import Foundation
import Testing

@testable import DODFeatureSearch

@Suite("SemanticRanker.cosine (DUT-1027)") struct SemanticRankerCosineTests {
    @Test func identicalVectorsScoreOne() {
        #expect(abs(SemanticRanker.cosine([1, 2], [1, 2]) - 1) < 1e-9)
    }

    @Test func orthogonalVectorsScoreZero() {
        #expect(SemanticRanker.cosine([1, 0], [0, 1]) == 0)
    }

    @Test func oppositeVectorsScoreMinusOne() {
        #expect(abs(SemanticRanker.cosine([1, 2], [-1, -2]) + 1) < 1e-9)
    }

    @Test func mismatchedLengthsScoreZero() {
        #expect(SemanticRanker.cosine([1], [1, 2]) == 0)
    }

    @Test func emptyVectorsScoreZero() {
        #expect(SemanticRanker.cosine([], []) == 0)
    }

    @Test func zeroVectorScoresZero() {
        #expect(SemanticRanker.cosine([0, 0], [1, 1]) == 0)
    }

    @Test func veryLongVectorsStillScoreOne() {
        let long = Array(repeating: 0.5, count: 100_000)
        #expect(abs(SemanticRanker.cosine(long, long) - 1) < 1e-9)
    }
}
