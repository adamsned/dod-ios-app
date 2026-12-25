import DODDesignSystem
import SwiftUI

extension CookJournalView {

    /// DUT-3198 — true while a non-blank query is entered.
    var isSearching: Bool {
        Self.isSearching(query: searchText)
    }

    /// DUT-3305 — the empty state shows only when a search is active and nothing matched.
    nonisolated static func showsNoMatches(query: String, matchCount: Int) -> Bool {
        isSearching(query: query) && matchCount == 0
    }

    var noMatchesView: some View {
        VStack(spacing: DODSpacing.xs) {
            Text("No Matching Cooks")
                .dodFont(DODType.heading)
                .foregroundStyle(DODColor.label)
            Text("Try a different dish or note.")
                .dodFont(DODType.body)
                .foregroundStyle(DODColor.labelSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(DODSpacing.xl)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("journal-no-matches")
    }
}
