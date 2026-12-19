import DODDomain
import Foundation

/// DUT-1027 — on-device semantic fallback for natural-language queries. Extension
/// split follows the `+T643` / `+Pipeline` pattern (main type is near the
/// `file_length` cap).
extension SearchViewModel {

    /// Max cached recipes embedded per query (bounds latency on a large cache).
    static let semanticCandidateLimit = 500

    /// Returns `merged` unchanged unless EVERY keyword source came back empty and
    /// `trimmed` looks like natural language; then returns the semantic ranking of
    /// the cached recipes (or `[]` when the ranker is unavailable / low confidence,
    /// which leaves the normal keyword empty/offline/error handling in charge).
    func semanticFallbackIfEmpty(
        merged: [RecipeListItem],
        contentMatches: [RecipeListItem],
        localItems: [RecipeListItem],
        trimmed: String
    ) async -> [RecipeListItem] {
        guard merged.isEmpty, contentMatches.isEmpty, localItems.isEmpty,
            NaturalLanguageQueryDetector.isNaturalLanguage(trimmed)
        else { return merged }
        let candidates =
            (try? await dependencies.recentCachedListItems(limit: Self.semanticCandidateLimit)) ?? []
        guard !candidates.isEmpty else { return merged }
        return await dependencies.semanticRank(query: trimmed, candidates: candidates) ?? merged
    }
}
