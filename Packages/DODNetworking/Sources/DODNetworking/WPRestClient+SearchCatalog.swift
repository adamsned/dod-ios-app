import DODDomain
import DODSupport
import Foundation

/// DUT-3101: fetch the whole site's search catalog in a handful of slim pages.
///
/// `?search=` with `_embed` returns full post bodies: ~11 MB and 7 to 10 s for a
/// common word like "chicken". The catalog instead asks for only the fields
/// Search matches on, which comes to ~1.2 MB for all ~280 posts. It joins two
/// collections:
/// - `/posts` (`_fields`, no embed): id, title, excerpt, dates, link, categories.
/// - `/wprm_recipe` (`_fields`): ingredient names, course / cuisine / keyword
///   tags, summary, total time and the card image, keyed by `parent_post_id`.
/// Posts with no recipe card (articles) borrow their image from a slim
/// `/media?include=` lookup.
extension WPRestClient {

    /// Page size for the catalog pull; WP's REST maximum.
    static let catalogPageSize = 100

    public func searchCatalog() async throws -> [SearchCatalogEntry] {
        async let postsTask = catalogPosts()
        async let cardsTask = catalogRecipeCards()
        let posts = try await postsTask
        // A recipe-card failure degrades to title/excerpt-only entries rather
        // than failing the whole catalog.
        let cards = (try? await cardsTask) ?? []

        var cardByPost: [Int: WPDTO.CatalogCard] = [:]
        for card in cards.compactMap(\.recipe) {
            guard let parent = card.parentPostID, cardByPost[parent] == nil else { continue }
            cardByPost[parent] = card
        }
        let missingImageIDs = posts.compactMap { post -> Int? in
            guard cardByPost[post.id]?.imageURL == nil, let media = post.featuredMedia, media > 0 else { return nil }
            return media
        }
        let mediaURLs = (try? await catalogMediaURLs(ids: missingImageIDs)) ?? [:]

        return posts.map { post in
            let card = cardByPost[post.id]
            let hero = card?.imageURL ?? post.featuredMedia.flatMap { mediaURLs[$0] }
            return SearchCatalogEntry(
                item: post.toRecipeListItem(heroImage: hero),
                ingredients: card?.ingredientNames ?? [],
                courses: card?.tags?.course?.names ?? [],
                cuisines: card?.tags?.cuisine?.names ?? [],
                keywords: (card?.tags?.keyword?.names ?? []) + (card?.tags?.suitablefordiet?.names ?? []),
                summary: HTMLSanitizer.plainText(from: card?.summary ?? ""),
                totalMinutes: card?.totalMinutes
            )
        }
    }

    // MARK: - Collections

    func catalogPosts() async throws -> [WPDTO.Post] {
        let fields = "id,slug,link,title,excerpt,date,date_gmt,modified_gmt,categories,featured_media"
        return try await allPages(path: "posts", fields: fields, decode: WPDTO.Post.self)
    }

    func catalogRecipeCards() async throws -> [WPDTO.CatalogRecipe] {
        let fields = [
            "id", "recipe.parent_post_id", "recipe.summary", "recipe.image_url", "recipe.total_time",
            "recipe.ingredients_flat", "recipe.tags",
        ].joined(separator: ",")
        return try await allPages(path: "wprm_recipe", fields: fields, decode: WPDTO.CatalogRecipe.self)
    }

    func catalogMediaURLs(ids: [Int]) async throws -> [Int: URL] {
        guard !ids.isEmpty else { return [:] }
        var result: [Int: URL] = [:]
        // `include=` is capped by `per_page`, so look ids up in chunks of 100.
        for chunk in stride(from: 0, to: ids.count, by: Self.catalogPageSize) {
            let slice = ids[chunk..<min(chunk + Self.catalogPageSize, ids.count)]
            let items: [URLQueryItem] = [
                URLQueryItem(name: "include", value: slice.map(String.init).joined(separator: ",")),
                URLQueryItem(name: "per_page", value: String(Self.catalogPageSize)),
                URLQueryItem(name: "_fields", value: "id,source_url"),
            ]
            let refs: LossyArray<WPDTO.MediaRef> = try await get(path: "media", queryItems: items)
            for ref in refs.elements { result[ref.id] = ref.sourceURL }
        }
        return result
    }

    /// Fetch page 1 (which reports `X-WP-TotalPages`), then every remaining page
    /// in parallel. Pages decode lossily so one malformed row never sinks the set.
    func allPages<Element: Decodable & Sendable>(
        path: String,
        fields: String,
        decode: Element.Type
    ) async throws -> [Element] {
        func query(_ page: Int) -> [URLQueryItem] {
            [
                URLQueryItem(name: "page", value: String(page)),
                URLQueryItem(name: "per_page", value: String(Self.catalogPageSize)),
                URLQueryItem(name: "_fields", value: fields),
            ]
        }
        let (first, totalPages): (LossyArray<Element>, Int) = try await getPaged(path: path, queryItems: query(1))
        guard totalPages > 1 else { return first.elements }
        var pages: [Int: [Element]] = [1: first.elements]
        try await withThrowingTaskGroup(of: (Int, [Element]).self) { group in
            for page in 2...totalPages {
                group.addTask {
                    let (lossy, _): (LossyArray<Element>, Int) = try await self.getPaged(
                        path: path,
                        queryItems: query(page)
                    )
                    return (page, lossy.elements)
                }
            }
            for try await (page, elements) in group { pages[page] = elements }
        }
        return pages.keys.sorted().flatMap { pages[$0] ?? [] }
    }
}

// MARK: - Wire format

extension WPDTO {

    /// `/media?_fields=id,source_url` row.
    struct MediaRef: Decodable, Sendable {
        let id: Int
        let sourceURL: URL?

        enum CodingKeys: String, CodingKey {
            case id
            case sourceURL = "source_url"
        }
    }

    /// `/wprm_recipe` row trimmed by `_fields`. Every field decodes leniently:
    /// WPRM emits PHP-flavoured JSON (an empty tag map arrives as `[]`, ids are
    /// sometimes strings), and a recipe we can't read should only lose that
    /// field, not the row.
    struct CatalogRecipe: Decodable, Sendable {
        let recipe: CatalogCard?
    }

    /// The `recipe` object inside a `/wprm_recipe` row.
    struct CatalogCard: Decodable, Sendable {
        let parentPostID: Int?
        let summary: String?
        let imageURL: URL?
        let totalMinutes: Int?
        let ingredientNames: [String]
        let tags: CatalogTags?

        enum CodingKeys: String, CodingKey {
            case summary, tags
            case parentPostID = "parent_post_id"
            case imageURL = "image_url"
            case totalTime = "total_time"
            case ingredientsFlat = "ingredients_flat"
        }

        init(from decoder: Decoder) throws {
            let box = try decoder.container(keyedBy: CodingKeys.self)
            parentPostID = box.lenientInt(.parentPostID)
            summary = try? box.decode(String.self, forKey: .summary)
            imageURL = (try? box.decode(String.self, forKey: .imageURL)).flatMap { WPDTO.parseOptionalURL($0) }
            totalMinutes = box.lenientInt(.totalTime).flatMap { $0 > 0 ? $0 : nil }
            let rows = (try? box.decode([CatalogIngredient].self, forKey: .ingredientsFlat)) ?? []
            ingredientNames = rows.compactMap { row in
                // Group headers ("Dough", "For the topping") aren't ingredients.
                guard row.type != "group", let name = row.name else { return nil }
                let clean = HTMLSanitizer.plainText(from: name)
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                return clean.isEmpty ? nil : clean
            }
            tags = try? box.decode(CatalogTags.self, forKey: .tags)
        }
    }

    struct CatalogIngredient: Decodable, Sendable {
        let name: String?
        let type: String?
    }

    struct CatalogTags: Decodable, Sendable {
        let course: [CatalogTerm]?
        let cuisine: [CatalogTerm]?
        let keyword: [CatalogTerm]?
        let suitablefordiet: [CatalogTerm]?
    }

    struct CatalogTerm: Decodable, Sendable {
        let name: String?
    }
}

extension [WPDTO.CatalogTerm] {
    var names: [String] {
        compactMap { term in
            term.name.map { HTMLSanitizer.plainText(from: $0) }.flatMap { $0.isEmpty ? nil : $0 }
        }
    }
}

extension KeyedDecodingContainer {
    /// An `Int` that may arrive as a JSON number or a numeric string.
    fileprivate func lenientInt(_ key: Key) -> Int? {
        if let value = try? decode(Int.self, forKey: key) { return value }
        if let text = try? decode(String.self, forKey: key) { return Int(text) }
        return nil
    }
}
