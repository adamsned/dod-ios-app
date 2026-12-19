import DODDomain
import Foundation

/// DUT-3101: what one on-device catalog search returns. Mirrors the two tiers
/// the Search screen already renders: the primary list and the labeled
/// "Recipes Using <term>" section.
public struct CatalogSearchResult: Sendable, Equatable {
    /// The primary list (title matches, or every match for a described query).
    public let titleMatches: [RecipeListItem]
    /// The "Recipes Using <term>" tier (ingredient / tag / body matches).
    public let usingMatches: [RecipeListItem]
    /// True when the meaning layer led ("something sweet for dessert"), in
    /// which case everything sits in `titleMatches` and the "Recipes Using"
    /// header (which would read oddly with a sentence in it) stays hidden.
    public let isMeaningBased: Bool

    public init(titleMatches: [RecipeListItem], usingMatches: [RecipeListItem], isMeaningBased: Bool) {
        self.titleMatches = titleMatches
        self.usingMatches = usingMatches
        self.isMeaningBased = isMeaningBased
    }
}

extension SearchCatalogIndex {

    /// Below this many title hits, a plain query naming a cooking cue is topped
    /// up with meaning matches ("spicy" also finds the jalapeño recipes).
    static let meaningTopUpThreshold = 6
    /// Cap on meaning matches so a vague query doesn't return the whole site.
    static let meaningResultCap = 40

    /// Search the catalog for `query`. A plain lookup ("peach cobbler",
    /// "chikcen") runs the keyword pass, with typo correction, split into the
    /// title and "Recipes Using" tiers exactly like the server results were. A
    /// described need ("something sweet for dessert", "easy chicken under 30
    /// minutes", "chili without beans") runs the meaning pass instead.
    public func search(_ query: String, neighbors: (any WordNeighborProvider)? = nil) -> CatalogSearchResult {
        var intent = SearchQueryIntent(query)
        let original = intent.tokens
        intent.tokens = intent.tokens.map(corrected)
        if intent.tokens.isEmpty, !intent.isDescriptive {
            // Every word was filler ("the best"); search what was typed.
            intent.tokens = SearchText.words(SearchText.normalize(query))
        }
        let descriptive = intent.isDescriptive || NaturalLanguageQueryDetector.isNaturalLanguage(query)

        if descriptive {
            let matches = meaningMatches(intent, neighbors: neighbors)
            return CatalogSearchResult(titleMatches: matches, usingMatches: [], isMeaningBased: true)
        }

        let keyword = keywordMatches(intent.tokens)
        // Tier titles against the corrected spelling when a typo was fixed.
        let tierQuery = intent.tokens == original ? query : intent.tokens.joined(separator: " ")
        let partition = SearchResultMerger.partition(query: tierQuery, restResults: keyword)
        // Course / cuisine lookups ("dessert", "italian") promote the tagged
        // recipes into the main list, right after the title hits.
        let tagged = categoryTagMatchIDs(intent.tokens, query: query)
        let titles = partition.titleMatches + partition.contentMatches.filter { tagged.contains($0.id) }
        var using = partition.contentMatches.filter { !tagged.contains($0.id) }
        if shouldTopUp(intent, keywordCount: keyword.count, titleCount: titles.count) {
            let seen = Set(keyword.map(\.id))
            // Lexicon cues stay curated ("spicy" → jalapeño, chipotle); only a
            // zero-hit query also leans on the word model as a rescue.
            let widen = keyword.isEmpty ? neighbors : nil
            using += meaningMatches(intent, neighbors: widen).filter { !seen.contains($0.id) }
        }
        return CatalogSearchResult(titleMatches: titles, usingMatches: using, isMeaningBased: false)
    }

    /// Top a plain query up with meaning matches when it found nothing, or
    /// when it names a cooking cue ("spicy", "breakfast") but few titles do.
    /// Plain ingredient words ("tomatoes") never top up, so "Recipes Using
    /// tomatoes" only ever lists recipes that use tomatoes.
    func shouldTopUp(_ intent: SearchQueryIntent, keywordCount: Int, titleCount: Int) -> Bool {
        if keywordCount == 0 { return true }
        let hasCue = intent.tokens.contains { CulinaryLexicon.concept(for: $0) != nil }
        return hasCue && titleCount < Self.meaningTopUpThreshold
    }

    // MARK: - Meaning pass

    /// One query word widened into weighted search terms.
    struct TermGroup {
        var terms: [(term: String, weight: Double)]
        var courses: Set<String>
    }

    func termGroups(for tokens: [String], neighbors: (any WordNeighborProvider)?) -> [TermGroup] {
        tokens.map { token in
            var group = TermGroup(terms: [(token, 1.0)], courses: [])
            if let concept = CulinaryLexicon.concept(for: token) {
                group.courses = concept.courses
                group.terms += concept.terms.map { ($0, 0.8) }
            }
            // Single words only: the word model has no phrases.
            if !token.contains(" "), let neighbors {
                for neighbor in neighbors.neighbors(of: token, count: 10) where neighbor.similarity >= 0.45 {
                    guard neighbor.word.count >= 3, !SearchText.stopWords.contains(neighbor.word) else { continue }
                    group.terms.append((neighbor.word, 0.6 * neighbor.similarity))
                }
            }
            return group
        }
    }

    /// Rank every post by how well it covers the query's term groups. A post
    /// matching all groups beats one matching some; title / course hits beat
    /// ingredient hits beat body hits. Cook-time caps and exclusions filter.
    func meaningMatches(_ intent: SearchQueryIntent, neighbors: (any WordNeighborProvider)?) -> [RecipeListItem] {
        let groups = termGroups(for: intent.tokens, neighbors: neighbors)
        var scored: [(doc: Doc, score: Double)] = []
        for doc in docs where passes(doc, intent) {
            var score = 0.0
            var covered = 0
            for group in groups {
                let best = groupScore(group, doc)
                if best > 0 { covered += 1 }
                score += best
            }
            if !groups.isEmpty {
                guard covered > 0 else { continue }
                score *= Double(covered) / Double(groups.count)
            }
            score += timeBonus(doc, intent)
            if score > 0 { scored.append((doc, score)) }
        }
        guard let best = scored.map(\.score).max() else { return [] }
        let floor = best * 0.35
        return Array(Self.ranked(scored.filter { $0.score >= floor }).prefix(Self.meaningResultCap))
    }

    func groupScore(_ group: TermGroup, _ doc: Doc) -> Double {
        var best = group.courses.isDisjoint(with: doc.courses) ? 0.0 : 0.9
        for (term, weight) in group.terms {
            let field: Double
            if doc.title.matches(term) {
                field = 1.0
            } else if doc.tags.matches(term) {
                field = 0.9
            } else if doc.ingredients.matches(term) {
                field = 0.7
            } else if doc.body.matches(term) {
                field = 0.4
            } else {
                continue
            }
            best = max(best, weight * field)
        }
        return best
    }

    /// Hard filters: an explicit cook-time cap and "without X".
    func passes(_ doc: Doc, _ intent: SearchQueryIntent) -> Bool {
        if let cap = intent.maxMinutes {
            guard let minutes = doc.totalMinutes, minutes <= cap else { return false }
        }
        for word in intent.excluded where doc.title.matches(word) || doc.ingredients.matches(word) {
            return false
        }
        return true
    }

    /// "quick" / "easy" / "weeknight" nudge shorter recipes up the list; with
    /// no other words ("something quick") it is the whole ranking.
    func timeBonus(_ doc: Doc, _ intent: SearchQueryIntent) -> Double {
        guard intent.prefersQuick || (intent.tokens.isEmpty && intent.maxMinutes != nil) else { return 0 }
        guard let minutes = doc.totalMinutes else { return 0 }
        if minutes <= 30 { return 0.5 }
        if minutes <= 45 { return 0.35 }
        if minutes <= 60 { return 0.15 }
        return 0
    }
}
