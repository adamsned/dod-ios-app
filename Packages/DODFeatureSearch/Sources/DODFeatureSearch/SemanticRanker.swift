import DODDomain
import Foundation

/// DUT-1027: turns text into a fixed-length vector. `nil` = cannot embed
/// (no on-device asset, empty text). Abstracted so tests use a stub.
public protocol SentenceEmbedder: Sendable {
    func vector(for text: String) -> [Double]?
}

/// DUT-1027: ranks recipe list items against a natural-language query by cosine
/// similarity of `title + excerpt` embeddings. Pure; no I/O.
public enum SemanticRanker {
    /// Below this cosine score a hit is dropped. If nothing clears it the result
    /// is `[]`, which is the "low confidence -> keyword search" signal.
    public static let minimumScore = 0.35

    public static func cosine(_ lhs: [Double], _ rhs: [Double]) -> Double {
        guard lhs.count == rhs.count, !lhs.isEmpty else { return 0 }
        var dot = 0.0
        var lhsNorm = 0.0
        var rhsNorm = 0.0
        for index in lhs.indices {
            dot += lhs[index] * rhs[index]
            lhsNorm += lhs[index] * lhs[index]
            rhsNorm += rhs[index] * rhs[index]
        }
        guard lhsNorm > 0, rhsNorm > 0 else { return 0 }
        return dot / (lhsNorm.squareRoot() * rhsNorm.squareRoot())
    }

    public static func document(for item: RecipeListItem) -> String {
        "\(item.title). \(item.excerpt)"
    }

    private struct Scored {
        let offset: Int
        let item: RecipeListItem
        let score: Double
    }

    /// Highest score first; ties keep input order (stable). Returns `[]` when the
    /// query cannot be embedded or no candidate scores >= `minimumScore`.
    public static func rank(
        query: String,
        candidates: [RecipeListItem],
        embedder: some SentenceEmbedder,
        minimumScore: Double = SemanticRanker.minimumScore
    ) -> [RecipeListItem] {
        guard let queryVector = embedder.vector(for: query) else { return [] }
        let scored: [Scored] =
            candidates
            .enumerated()
            .compactMap { offset, item in
                guard let vector = embedder.vector(for: document(for: item)) else { return nil }
                return Scored(offset: offset, item: item, score: cosine(queryVector, vector))
            }
        return
            scored
            .filter { $0.score >= minimumScore }
            .sorted { $0.score != $1.score ? $0.score > $1.score : $0.offset < $1.offset }
            .map(\.item)
    }
}
