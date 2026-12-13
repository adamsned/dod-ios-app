import Foundation
import NaturalLanguage

/// DUT-1027: `SentenceEmbedder` backed by `NLEmbedding.sentenceEmbedding(for: .english)`.
/// Fully on-device. Returns `nil` when the OS has no English sentence model
/// available (callers treat that as "low confidence -> keyword search").
public struct NLSentenceEmbedder: SentenceEmbedder {
    /// Loaded once; the model is read-only after load.
    nonisolated(unsafe) private static let embedding = NLEmbedding.sentenceEmbedding(for: .english)

    public init() {}

    public func vector(for text: String) -> [Double]? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return Self.embedding?.vector(for: trimmed)
    }
}
