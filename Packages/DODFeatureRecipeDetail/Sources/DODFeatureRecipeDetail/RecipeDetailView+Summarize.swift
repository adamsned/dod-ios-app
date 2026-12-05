import DODDesignSystem
import SwiftUI

// DUT-1386 — the on-device "Summarize" affordance moved out of the toolbar
// (where it was an unlabeled sparkle icon) to a labeled control right under
// the recipe/article header. DUT-2945 — it now sits beside "Ask the Recipe" as
// an equal-weight pill, and the summary drops down inline as a card (see
// ``SummaryHeader``) instead of opening a sheet. Lives in its own file because
// `RecipeDetailView.swift` is at the SwiftLint length cap.
extension RecipeDetailView {

    /// The first rows under the hero: the Summarize / Ask the Recipe pills and
    /// the inline summary card (each pill only when usable: absent, never
    /// disabled, everywhere else), then the publish date + Jump row.
    func headerRow(proxy: ScrollViewProxy) -> some View {
        VStack(alignment: .leading, spacing: DODSpacing.sm) {
            let model = summaryHeaderModel
            let showsAsk = viewModel.isAskRecipeAvailable
            if model.isVisible(showsAsk: showsAsk) {
                SummaryHeader(model: model, askRecipe: showsAsk ? viewModel : nil)
                    .padding(.horizontal, DODSpacing.md)
            }
            dateAndJumpRow(proxy: proxy)
        }
    }

    /// The summary state + actions shared by the recipe header and
    /// ``ArticleDetailView``.
    var summaryHeaderModel: SummaryHeaderModel {
        SummaryHeaderModel(
            state: viewModel.summary,
            onToggle: summarizeAction,
            onClose: { viewModel.dismissSummary() }
        )
    }

    /// Toggles the inline summary card for the open recipe or article: starts
    /// the on-device summary when the card is closed, collapses it when open.
    /// `nil` when summarizing isn't possible right now (no model, nothing
    /// cached), which hides the Summarize pill.
    var summarizeAction: (() -> Void)? {
        guard viewModel.isSummaryAvailable, !viewModel.summaryBodyText.isEmpty else { return nil }
        let viewModel = viewModel
        return {
            switch SummaryTapAction.resolve(for: viewModel.summary) {
            case .request:
                Task { await viewModel.requestSummary() }
            case .collapse:
                viewModel.dismissSummary()
            }
        }
    }
}
