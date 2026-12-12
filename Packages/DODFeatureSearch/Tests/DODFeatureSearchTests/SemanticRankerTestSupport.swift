import DODDomain
import Foundation

@testable import DODFeatureSearch

/// Stub embedder: the first key that prefixes the text supplies the vector.
struct StubEmbedder: SentenceEmbedder {
    let vectors: [String: [Double]]

    func vector(for text: String) -> [Double]? {
        vectors.first { text.hasPrefix($0.key) }?.value
    }
}

enum SemanticRankerFixtures {
    static func item(_ id: Int, _ title: String) -> RecipeListItem {
        RecipeListItem(id: id, title: title, excerpt: "x", publishedAt: Date(timeIntervalSince1970: 0))
    }
}
