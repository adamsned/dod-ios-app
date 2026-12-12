import DODDomain
import Foundation
import Testing

@testable import DODFeatureSearch

@Suite("SemanticRanker.document (DUT-1027)") struct SemanticRankerDocumentTests {
    private func item(title: String, excerpt: String) -> RecipeListItem {
        RecipeListItem(id: 1, title: title, excerpt: excerpt, publishedAt: Date(timeIntervalSince1970: 0))
    }

    @Test func joinsTitleAndExcerpt() {
        let doc = SemanticRanker.document(for: item(title: "Chicken Soup", excerpt: "Warm and easy"))
        #expect(doc == "Chicken Soup. Warm and easy")
    }

    @Test func emptyExcerptKeepsTitlePrefix() {
        let doc = SemanticRanker.document(for: item(title: "Pie", excerpt: ""))
        #expect(doc == "Pie. ")
    }

    @Test func emptyTitleAndExcerpt() {
        let doc = SemanticRanker.document(for: item(title: "", excerpt: ""))
        #expect(doc == ". ")
    }

    @Test func veryLongExcerptIsKeptWhole() {
        let long = String(repeating: "a", count: 50_000)
        let doc = SemanticRanker.document(for: item(title: "T", excerpt: long))
        #expect(doc.count == 50_003)
    }
}
