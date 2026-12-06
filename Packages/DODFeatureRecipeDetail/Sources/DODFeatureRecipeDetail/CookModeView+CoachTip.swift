import DODDesignSystem
import SwiftUI

/// DUT-2946 — what the Cook Mode coach card shows for the current step. Pure so
/// the priority rule is unit-testable without SwiftUI.
///
/// The first-cook training-wheels note (DUT-986) is the more specific coaching
/// for a high-anxiety step, so it wins over the generic live nudge (DUT-967);
/// otherwise the nudge shows on its own. The nudge still feeds the Live
/// Activity either way.
struct CookModeCoachTip: Equatable, Sendable {
    /// The main reassurance line.
    let headline: String
    /// An optional quieter follow-up (the training-wheels checkpoint).
    let detail: String?

    static func make(nudge: String?, trainingWheels note: TrainingWheels.Note?) -> CookModeCoachTip? {
        if let note {
            return CookModeCoachTip(headline: note.reassurance, detail: note.checkpoint)
        }
        guard let nudge, !nudge.isEmpty else { return nil }
        return CookModeCoachTip(headline: nudge, detail: nil)
    }
}

extension CookModeView {

    /// DUT-2946 — the compact coach card that sits directly under the step text,
    /// so it reads as that step's tip instead of an afterthought trailing the
    /// step. App card styling: `surfaceElevated` fill on the standard card radius,
    /// primary/secondary text, accent only on the small leading icon.
    @ViewBuilder
    var coachTipCard: some View {
        if let tip = CookModeCoachTip.make(
            nudge: viewModel.currentCoachNudge,
            trainingWheels: viewModel.trainingWheelsNote
        ) {
            HStack(alignment: .firstTextBaseline, spacing: DODSpacing.sm) {
                Image(systemName: "lightbulb.fill")
                    .dodFont(DODType.body)
                    .foregroundStyle(DODColor.accent)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: DODSpacing.xxs) {
                    Text(tip.headline)
                        .dodFont(DODType.body)
                        .foregroundStyle(DODColor.label)
                    if let detail = tip.detail {
                        Text(detail)
                            .dodFont(DODType.detail)
                            .foregroundStyle(DODColor.labelSecondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.vertical, DODSpacing.sm)
            .padding(.horizontal, DODSpacing.md)
            .background(
                DODColor.surfaceElevated,
                in: RoundedRectangle(cornerRadius: DODRadius.standard, style: .continuous)
            )
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("cook-mode-coach-tip")
        }
    }
}
