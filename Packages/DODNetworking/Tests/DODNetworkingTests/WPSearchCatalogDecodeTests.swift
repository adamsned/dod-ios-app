import DODDomain
import Foundation
import Testing

@testable import DODNetworking

/// DUT-3101: the search catalog joins slim `/posts` rows with WPRM recipe cards
/// and tolerates WPRM's PHP-flavoured JSON (string ids, `[]` for an empty tag
/// map, group-header ingredient rows).
@Suite("WPRestClient.searchCatalog (DUT-3101)") struct WPSearchCatalogDecodeTests {

    private let posts = """
        [
          {
            "id": 1, "slug": "skillet-cobbler", "link": "https://example.com/skillet-cobbler/",
            "title": { "rendered": "Skillet Cobbler &amp; Cream" }, "excerpt": { "rendered": "<p>Warm.</p>" },
            "date_gmt": "2026-12-01T10:00:00", "categories": [7], "featured_media": 0
          },
          {
            "id": 2, "slug": "seasoning-guide", "link": "https://example.com/seasoning-guide/",
            "title": { "rendered": "Seasoning Guide" }, "excerpt": { "rendered": "<p>How to.</p>" },
            "date_gmt": "2026-11-01T10:00:00", "categories": [9], "featured_media": 77
          }
        ]
        """

    private let cards = """
        [
          {
            "id": 501,
            "recipe": {
              "parent_post_id": "1",
              "summary": "<p>A <b>sweet</b> fruit dessert.</p>",
              "image_url": "https://example.com/cobbler-card.jpg",
              "total_time": "45",
              "ingredients_flat": [
                { "name": "Filling", "type": "group" },
                { "name": "peaches", "type": "ingredient" },
                { "name": "jalape&ntilde;o", "type": "ingredient" }
              ],
              "tags": {
                "course": [{ "name": "Dessert" }],
                "cuisine": [{ "name": "American" }],
                "keyword": [{ "name": "skillet cobbler" }],
                "suitablefordiet": []
              }
            }
          },
          { "id": 502, "recipe": { "parent_post_id": 999, "tags": [], "total_time": "0" } }
        ]
        """

    private let media = """
        [{ "id": 77, "source_url": "https://example.com/seasoning.jpg" }]
        """

    private func client() async -> WPRestClient {
        let fake = FakeHTTPClient()
        await fake.stub(urlContaining: "wp/v2/posts", json: Data(posts.utf8))
        await fake.stub(urlContaining: "wprm_recipe", json: Data(cards.utf8))
        await fake.stub(urlContaining: "wp/v2/media", json: Data(media.utf8))
        return WPRestClient(httpClient: fake)
    }

    @Test func joinsPostsWithTheirRecipeCards() async throws {
        let entries = try await client().searchCatalog()
        #expect(entries.map(\.item.id) == [1, 2])

        let cobbler = try #require(entries.first)
        #expect(cobbler.item.title == "Skillet Cobbler & Cream")
        #expect(cobbler.item.categoryIDs == [7])
        #expect(cobbler.item.heroImage?.absoluteString == "https://example.com/cobbler-card.jpg")
        #expect(cobbler.ingredients == ["peaches", "jalapeño"])
        #expect(cobbler.courses == ["Dessert"])
        #expect(cobbler.cuisines == ["American"])
        #expect(cobbler.keywords == ["skillet cobbler"])
        #expect(cobbler.summary == "A sweet fruit dessert.")
        #expect(cobbler.totalMinutes == 45)
    }

    @Test func anArticleBorrowsItsFeaturedImage() async throws {
        let entries = try await client().searchCatalog()
        let article = try #require(entries.last)
        #expect(article.ingredients.isEmpty)
        #expect(article.totalMinutes == nil)
        #expect(article.item.heroImage?.absoluteString == "https://example.com/seasoning.jpg")
    }
}
