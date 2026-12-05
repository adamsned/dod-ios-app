import CoreGraphics
import Testing

@testable import DODFeatureRecipeDetail

/// L1 coverage for DUT-2945: the pure decisions behind the inline summary
/// header (pill row layout, card content per state, Summarize tap toggle,
/// header visibility, and the equal-width pill math).
@Suite("Summary header logic (DUT-2945)")
struct SummaryHeaderLogicTests {

    // MARK: - Row layout

    @Test func bothAffordancesSitSideBySide() {
        #expect(SummaryActionRowLayout.resolve(showsSummarize: true, showsAsk: true) == .pair)
    }

    @Test func oneAffordanceShowsAlone() {
        #expect(SummaryActionRowLayout.resolve(showsSummarize: true, showsAsk: false) == .single)
        #expect(SummaryActionRowLayout.resolve(showsSummarize: false, showsAsk: true) == .single)
    }

    @Test func noAffordanceHidesTheRow() {
        #expect(SummaryActionRowLayout.resolve(showsSummarize: false, showsAsk: false) == .none)
    }

    // MARK: - Card content

    @Test func idleCollapsesTheCard() {
        #expect(SummaryCardContent(state: .idle) == nil)
    }

    @Test func eachNonIdleStateMapsToCardContent() {
        #expect(SummaryCardContent(state: .loading) == .loading)
        #expect(SummaryCardContent(state: .loaded(text: "Short.")) == .loaded(text: "Short."))
        #expect(SummaryCardContent(state: .notFound) == .notFound)
    }

    // MARK: - Summarize tap toggles

    @Test func tapWhileClosedRequestsASummary() {
        #expect(SummaryTapAction.resolve(for: .idle) == .request)
    }

    @Test func tapWhileOpenCollapsesTheCard() {
        #expect(SummaryTapAction.resolve(for: .loading) == .collapse)
        #expect(SummaryTapAction.resolve(for: .loaded(text: "Short.")) == .collapse)
        #expect(SummaryTapAction.resolve(for: .notFound) == .collapse)
    }

    // MARK: - Header visibility

    @Test func unavailableHeaderIsHiddenUnlessAskShows() {
        #expect(!SummaryHeaderModel.unavailable.isVisible(showsAsk: false))
        #expect(SummaryHeaderModel.unavailable.isVisible(showsAsk: true))
    }

    @Test func summarizeOrAnOpenCardMakesTheHeaderVisible() {
        let withToggle = SummaryHeaderModel(state: .idle, onToggle: {}, onClose: {})
        #expect(withToggle.isVisible(showsAsk: false))
        let openCard = SummaryHeaderModel(state: .loading, onToggle: nil, onClose: {})
        #expect(openCard.isVisible(showsAsk: false))
    }

    // MARK: - Equal-width pill math

    @Test func columnIsTheWidestIdealWidth() {
        #expect(EqualWidthMetrics.columnWidth(idealWidths: [120, 164]) == 164)
        #expect(EqualWidthMetrics.columnWidth(idealWidths: []) == 0)
    }

    @Test func rowWidthIsColumnsPlusSpacing() {
        #expect(EqualWidthMetrics.rowWidth(columnWidth: 164, count: 2, spacing: 8) == 336)
        #expect(EqualWidthMetrics.rowWidth(columnWidth: 164, count: 1, spacing: 8) == 164)
        #expect(EqualWidthMetrics.rowWidth(columnWidth: 164, count: 0, spacing: 8) == 0)
    }
}
