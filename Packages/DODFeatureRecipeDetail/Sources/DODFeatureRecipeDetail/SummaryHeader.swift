import DODDesignSystem
import SwiftUI

/// DUT-2945 — the header block under the recipe/article title: the Summarize
/// and Ask the Recipe pills on one row, and the inline summary card that drops
/// down beneath them (replacing the old summary sheet).
///
/// The card is driven by a local mirror of the view model's summary state,
/// updated inside `withAnimation`, so the whole page (the date row and
/// everything below it) slides down with the card instead of jumping. Reduce
/// Motion makes the change instant.
struct SummaryHeader: View {

    let model: SummaryHeaderModel
    /// Non-`nil` shows Ask the Recipe beside Summarize (recipes only).
    let askRecipe: RecipeDetailViewModel?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shownState: RecipeDetailViewModel.SummaryState

    init(model: SummaryHeaderModel, askRecipe: RecipeDetailViewModel? = nil) {
        self.model = model
        self.askRecipe = askRecipe
        _shownState = State(initialValue: model.state)
    }

    private static let revealAnimation: Animation = .spring(response: 0.35, dampingFraction: 0.85)

    var body: some View {
        VStack(alignment: .leading, spacing: DODSpacing.sm) {
            actionRow
                // Keep the pills above the card so it slides out from under them.
                .zIndex(1)
            if let content = SummaryCardContent(state: shownState) {
                SummaryCard(content: content, onClose: model.onClose)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .onChange(of: model.state) { _, newState in
            withAnimation(reduceMotion ? nil : Self.revealAnimation) {
                shownState = newState
            }
        }
    }

    @ViewBuilder
    private var actionRow: some View {
        let layout = SummaryActionRowLayout.resolve(
            showsSummarize: model.onToggle != nil,
            showsAsk: askRecipe != nil
        )
        switch layout {
        case .none:
            EmptyView()
        case .single:
            pills(expands: false)
        case .pair:
            // Side by side at equal width; a vertical stack when the pair is
            // too wide for the column (large Dynamic Type).
            ViewThatFits(in: .horizontal) {
                EqualWidthHStack(spacing: DODSpacing.xs) {
                    pills(expands: true)
                }
                VStack(alignment: .leading, spacing: DODSpacing.xs) {
                    pills(expands: true)
                }
            }
        }
    }

    @ViewBuilder
    private func pills(expands: Bool) -> some View {
        if let onToggle = model.onToggle {
            SummarizeButton(isActive: shownState != .idle, expands: expands, action: onToggle)
        }
        if let askRecipe {
            AskRecipeButton(viewModel: askRecipe, expands: expands)
        }
    }
}

/// DUT-1386 / DUT-2945 — the "Summarize" pill. Toggles the inline summary
/// card; while the card is open it shows a filled, selected state.
struct SummarizeButton: View {

    let isActive: Bool
    var expands = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            SummaryRowPill(title: "Summarize", systemImage: "sparkles", isActive: isActive, expands: expands)
        }
        .buttonStyle(.dodPressable)
        .accessibilityIdentifier("dod.detail.summary.button")
        .accessibilityAddTraits(isActive ? .isSelected : [])
        .accessibilityHint(isActive ? "Hides the summary" : "Summarizes this on your device with Apple Intelligence")
    }
}

/// DUT-2945 — the shared Capsule pill label for the Summarize and Ask the
/// Recipe buttons, so the pair has the same height, padding and style. The
/// active state fills the pill with the accent (a pill fill, never a card).
struct SummaryRowPill: View {

    let title: LocalizedStringKey
    let systemImage: String
    var isActive = false
    /// Stretch to the proposed width (equal-width pair / vertical fallback).
    var expands = false

    private static let font: Font = DODType.detail.weight(.semibold)

    var body: some View {
        Label(title, systemImage: systemImage)
            .dodFont(Self.font)
            .foregroundStyle(isActive ? DODColor.labelOnAccent : DODColor.accent)
            .padding(.horizontal, DODSpacing.md)
            .frame(maxWidth: expands ? .infinity : nil, minHeight: 44)
            .background(Capsule().fill(isActive ? DODColor.accent : DODColor.surfaceElevated))
            .contentShape(Capsule())
    }
}

/// A horizontal stack that gives every child the widest child's ideal width
/// and never stretches past that, so the pill pair reads as equal weight.
/// Its ideal width is the full equal-width row, which lets `ViewThatFits`
/// fall back to the vertical stack when that row doesn't fit.
struct EqualWidthHStack: Layout {

    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }
        let column = EqualWidthMetrics.columnWidth(idealWidths: sizes.map(\.width))
        return CGSize(
            width: EqualWidthMetrics.rowWidth(columnWidth: column, count: subviews.count, spacing: spacing),
            height: sizes.map(\.height).max() ?? 0
        )
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let column = EqualWidthMetrics.columnWidth(
            idealWidths: subviews.map { $0.sizeThatFits(.unspecified).width }
        )
        var originX = bounds.minX
        for subview in subviews {
            subview.place(
                at: CGPoint(x: originX, y: bounds.midY),
                anchor: .leading,
                proposal: ProposedViewSize(width: column, height: bounds.height)
            )
            originX += column + spacing
        }
    }
}
