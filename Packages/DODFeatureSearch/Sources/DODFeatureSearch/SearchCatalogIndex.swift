import DODDomain
import Foundation

/// DUT-3101: the on-device search catalog, prepared for instant matching.
///
/// Holds every post's searchable text, normalized once at build time, so a
/// keystroke search over the ~280-post catalog is a few milliseconds of string
/// work on device: no network, works offline. Built from the
/// `SearchCatalogEntry` rows `SearchCatalogStore` keeps on disk.
public struct SearchCatalogIndex: Sendable {

    /// One prepared post: normalized fields + their word lists.
    struct Doc: Sendable {
        let item: RecipeListItem
        let title: Field
        let tags: Field
        let ingredients: Field
        let body: Field
        let courses: Set<String>
        /// Normalized course + cuisine tags, for exact category lookups.
        let categoryTags: Set<String>
        let totalMinutes: Int?
        let categoryIDs: [Int]
    }

    struct Field: Sendable {
        let text: String
        let words: [String]

        init(_ parts: [String]) {
            text = parts.map(SearchText.normalize).filter { !$0.isEmpty }.joined(separator: " | ")
            words = SearchText.words(text.replacingOccurrences(of: "|", with: " "))
        }

        func matches(_ token: String) -> Bool {
            SearchText.matches(token, words: words, text: text)
        }
    }

    let docs: [Doc]
    /// Every distinct word in the catalog, for typo correction.
    let vocabulary: Set<String>

    public init(entries: [SearchCatalogEntry]) {
        var vocabulary: Set<String> = []
        docs = entries.map { entry in
            let doc = Doc(
                item: Self.withCookTime(entry.item, minutes: entry.totalMinutes),
                title: Field([entry.item.title]),
                tags: Field(entry.courses + entry.cuisines + entry.keywords),
                ingredients: Field(entry.ingredients),
                body: Field([entry.item.excerpt, entry.summary]),
                courses: Set(entry.courses.map(SearchText.normalize)),
                categoryTags: Set((entry.courses + entry.cuisines).map(SearchText.normalize)),
                totalMinutes: entry.totalMinutes,
                categoryIDs: entry.item.categoryIDs ?? []
            )
            for field in [doc.title, doc.tags, doc.ingredients] {
                vocabulary.formUnion(field.words.filter { $0.count >= 3 })
            }
            return doc
        }
        self.vocabulary = vocabulary
    }

    public var count: Int { docs.count }

    /// Category ids per post, from the catalog (backs the category filter chip
    /// without a store or network round trip).
    public func categoryIDs(forRecipeIDs ids: [Int]) -> [Int: [Int]] {
        let wanted = Set(ids)
        var result: [Int: [Int]] = [:]
        for doc in docs where wanted.contains(doc.item.id) { result[doc.item.id] = doc.categoryIDs }
        return result
    }

    /// Total cook seconds per post, from the WPRM card (backs the cook-time
    /// filter without the per-recipe HTML fetch it used to need).
    public func totalSeconds(forRecipeIDs ids: [Int]) -> [Int: Int] {
        let wanted = Set(ids)
        var result: [Int: Int] = [:]
        for doc in docs where wanted.contains(doc.item.id) {
            if let minutes = doc.totalMinutes { result[doc.item.id] = minutes * 60 }
        }
        return result
    }

    // MARK: - Keyword search

    /// Every post that contains ALL of `tokens` somewhere (title, tags,
    /// ingredients, excerpt/summary), best first: a title hit outranks a tag
    /// hit, which outranks an ingredient hit, which outranks a body hit; ties
    /// go to the newest post.
    func keywordMatches(_ tokens: [String]) -> [RecipeListItem] {
        guard !tokens.isEmpty else { return [] }
        var scored: [(doc: Doc, score: Double)] = []
        for doc in docs {
            var total = 0.0
            var matchedAll = true
            for token in tokens {
                let weight = Self.bestFieldWeight(token, in: doc)
                guard weight > 0 else {
                    matchedAll = false
                    break
                }
                total += weight
            }
            if matchedAll { scored.append((doc, total)) }
        }
        return Self.ranked(scored)
    }

    /// Ids of posts whose course or cuisine tag IS the query ("dessert",
    /// "italian", "side dish"), so those lead the main list instead of sitting
    /// under "Recipes Using".
    func categoryTagMatchIDs(_ tokens: [String], query: String) -> Set<Int> {
        guard !tokens.isEmpty else { return [] }
        // Both the filtered phrase and the raw one: "side dish" keeps "dish".
        let phrases = [tokens.joined(separator: " "), SearchText.normalize(query)]
        let forms = Set(phrases.flatMap(SearchText.variants))
        return Set(docs.filter { !$0.categoryTags.isDisjoint(with: forms) }.map(\.item.id))
    }

    static func bestFieldWeight(_ token: String, in doc: Doc) -> Double {
        if doc.title.matches(token) { return 4 }
        if doc.tags.matches(token) { return 3 }
        if doc.ingredients.matches(token) { return 2 }
        if doc.body.matches(token) { return 1 }
        return 0
    }

    static func ranked(_ scored: [(doc: Doc, score: Double)]) -> [RecipeListItem] {
        let ordered = scored.enumerated().sorted { lhs, rhs in
            if lhs.element.score != rhs.element.score { return lhs.element.score > rhs.element.score }
            let left = lhs.element.doc.item.publishedAt
            let right = rhs.element.doc.item.publishedAt
            if left != right { return left > right }
            return lhs.offset < rhs.offset
        }
        return ordered.map(\.element.doc.item)
    }

    /// Swap a token nobody in the catalog contains for the closest catalog word
    /// (one typo for short words, two for long ones): "chikcen" → "chicken".
    /// Returns the token unchanged when it already matches or nothing is close.
    func corrected(_ token: String) -> String {
        guard token.count >= 4, !token.contains(" ") else { return token }
        if docs.contains(where: { Self.bestFieldWeight(token, in: $0) > 0 }) { return token }
        let limit = token.count >= 8 ? 2 : 1
        var best: (word: String, distance: Int)?
        for word in vocabulary {
            let distance = SearchText.distance(token, word, limit: limit)
            guard distance <= limit else { continue }
            // Closest wins; ties break alphabetically so the pick is stable.
            let beatsCurrent = best.map { distance < $0.distance || (distance == $0.distance && word < $0.word) }
            if beatsCurrent ?? true { best = (word, distance) }
        }
        return best?.word ?? token
    }

    /// Fill `totalTimeDisplay` from the WPRM card so result rows show a cook
    /// time without the per-recipe fetch.
    static func withCookTime(_ item: RecipeListItem, minutes: Int?) -> RecipeListItem {
        guard item.totalTimeDisplay == nil, let minutes, minutes > 0 else { return item }
        return RecipeListItem(
            id: item.id,
            title: item.title,
            excerpt: item.excerpt,
            heroImage: item.heroImage,
            publishedAt: item.publishedAt,
            updatedAt: item.updatedAt,
            totalTimeDisplay: CookTimeFormatter.label(seconds: minutes * 60),
            canonicalURL: item.canonicalURL,
            categoryIDs: item.categoryIDs
        )
    }
}
