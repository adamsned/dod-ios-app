import DODSupport
import Foundation

extension CookJournalView {

    /// DUT-3198 — the journal rows matching a search query. A blank (or
    /// whitespace-only) query returns every cook; otherwise the recipe title or
    /// note must contain the trimmed query, ignoring case and accents. Order is kept.
    nonisolated static func matching(_ cooks: [CookLogEntry], query: String) -> [CookLogEntry] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return cooks }
        return cooks.filter { cook in
            cook.recipeTitle.localizedStandardContains(trimmed)
                || (cook.note?.localizedStandardContains(trimmed) ?? false)
        }
    }
}
