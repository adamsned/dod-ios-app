import DODDesignSystem
import SwiftUI

/// DUT-1862 / DUT-2945 — the "Ask the Recipe" pill under the recipe header,
/// beside ``SummarizeButton`` with the same ``SummaryRowPill`` style. The
/// caller only shows it when `viewModel.isAskRecipeAvailable` (absent, never
/// disabled).
struct AskRecipeButton: View {
    let viewModel: RecipeDetailViewModel
    /// Stretch to the proposed width (equal-width pair / vertical fallback).
    var expands = false
    @State private var showAsk = false

    var body: some View {
        Button {
            showAsk = true
        } label: {
            SummaryRowPill(
                title: "Ask the Recipe",
                systemImage: "bubble.left.and.text.bubble.right",
                expands: expands
            )
        }
        .buttonStyle(.dodPressable)
        .accessibilityIdentifier("dod.detail.askRecipe.button")
        .accessibilityHint("Ask a question about this recipe on your device")
        .sheet(isPresented: $showAsk) {
            AskRecipeSheet(viewModel: viewModel)
        }
    }
}
