import CoreGraphics

// DUT-2945 — pure decisions behind the inline summary header (the Summarize +
// Ask the Recipe pill row and the drop-down summary card). Kept free of
// SwiftUI view code so L1 can cover every branch on the macOS test host.

/// How the Summarize / Ask the Recipe pill row is laid out.
enum SummaryActionRowLayout: Equatable, Sendable {
    /// Neither affordance is available: no row at all.
    case none
    /// Exactly one pill, at its natural width.
    case single
    /// Both pills, side by side at equal width (falling back to a vertical
    /// stack when the pair is too wide, e.g. at large Dynamic Type).
    case pair

    static func resolve(showsSummarize: Bool, showsAsk: Bool) -> Self {
        switch (showsSummarize, showsAsk) {
        case (true, true): .pair
        case (true, false), (false, true): .single
        case (false, false): .none
        }
    }
}

/// What the inline summary card shows for a given summary state; `nil` (from
/// ``init(state:)``) means the card is collapsed.
enum SummaryCardContent: Equatable, Sendable {
    case loading
    case loaded(text: String)
    case notFound

    init?(state: RecipeDetailViewModel.SummaryState) {
        switch state {
        case .idle: return nil
        case .loading: self = .loading
        case .loaded(let text): self = .loaded(text: text)
        case .notFound: self = .notFound
        }
    }
}

/// What a tap on the Summarize pill does: it toggles the card.
enum SummaryTapAction: Equatable, Sendable {
    /// Card closed: start a summary (which opens the card in `.loading`).
    case request
    /// Card open (loading, loaded or not found): collapse it.
    case collapse

    static func resolve(for state: RecipeDetailViewModel.SummaryState) -> Self {
        state == .idle ? .request : .collapse
    }
}

/// Inputs for ``SummaryHeader``: the observed summary state plus the two
/// actions. `onToggle == nil` means Summarize is unavailable (no on-device
/// model or nothing cached to summarize), so its pill is absent.
struct SummaryHeaderModel {
    let state: RecipeDetailViewModel.SummaryState
    let onToggle: (() -> Void)?
    let onClose: () -> Void

    /// No Summarize pill and nothing to show.
    static var unavailable: Self {
        Self(state: .idle, onToggle: nil, onClose: {})
    }

    /// Whether the header renders anything. Call sites skip it entirely when
    /// this is `false` so an empty header doesn't add stack spacing.
    func isVisible(showsAsk: Bool) -> Bool {
        onToggle != nil || showsAsk || state != .idle
    }
}

/// Width math for ``EqualWidthHStack``: every column is as wide as the widest
/// child's ideal width, so the pair reads as equal-weight pills.
enum EqualWidthMetrics {

    static func columnWidth(idealWidths: [CGFloat]) -> CGFloat {
        idealWidths.max() ?? 0
    }

    static func rowWidth(columnWidth: CGFloat, count: Int, spacing: CGFloat) -> CGFloat {
        guard count > 0 else { return 0 }
        return columnWidth * CGFloat(count) + spacing * CGFloat(count - 1)
    }
}
