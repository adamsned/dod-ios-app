import DODDesignSystem
import SwiftUI

/// US-54 / T-932 (AC-54.2), DUT-2945 — the on-device recipe/article summary,
/// shown inline as a card that drops down under the Summarize pill (it used to
/// be a sheet).
///
/// Renders ``SummaryCardContent``: a brief loading state while the on-device
/// model runs, the summary text on success, and a graceful message when there
/// is no summary (unavailable / empty body / model error / guardrail rejection;
/// the service never throws). Read-only: it shows the summary, it changes
/// nothing. A small close control in the header collapses it.
///
/// Copy conventions (CL-305 / feedback): Title Case heading + controls,
/// sentence-case body, no em dashes. Card style: `surfaceElevated` fill with
/// `DODRadius.standard` continuous corners; the accent is only on the icon.
struct SummaryCard: View {

    let content: SummaryCardContent
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: DODSpacing.xs) {
            header
            bodyContent
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DODSpacing.md)
        .background(
            DODColor.surfaceElevated,
            in: RoundedRectangle(cornerRadius: DODRadius.standard, style: .continuous)
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("dod.detail.summary.card")
    }

    /// Sparkles + "Summary" + the close control.
    private var header: some View {
        HStack(spacing: DODSpacing.xs) {
            Image(systemName: "sparkles")
                .foregroundStyle(DODColor.accent)
                .accessibilityHidden(true)
            Text("Summary")
                .dodFont(DODType.detail.weight(.semibold))
                .foregroundStyle(DODColor.label)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: DODSpacing.xs)
            closeButton
        }
    }

    /// A small circled xmark. The hit area is a full 44pt square; the negative
    /// padding keeps it from making the header row taller.
    private var closeButton: some View {
        Button(action: onClose) {
            Image(systemName: "xmark")
                .font(.system(.caption, weight: .bold))
                .foregroundStyle(DODColor.labelSecondary)
                .frame(width: 28, height: 28)
                .background(Circle().fill(DODColor.surfaceDivider))
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.dodPressable)
        .padding(-DODSpacing.xs)
        .accessibilityLabel("Close Summary")
        .accessibilityIdentifier("dod.detail.summary.close")
    }

    @ViewBuilder
    private var bodyContent: some View {
        switch content {
        case .loading:
            loadingBody
        case .loaded(let text):
            Text(text)
                .dodFont(DODType.body)
                .foregroundStyle(DODColor.label)
                .fixedSize(horizontal: false, vertical: true)
                .textSelection(.enabled)
                .accessibilityIdentifier("dod.detail.summary.result")
        case .notFound:
            Text("We couldn't summarize this one right now. Please try again later.")
                .dodFont(DODType.body)
                .foregroundStyle(DODColor.labelSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("dod.detail.summary.empty")
        }
    }

    /// Brief loading state while the on-device model runs.
    private var loadingBody: some View {
        HStack(spacing: DODSpacing.sm) {
            ProgressView()
                .tint(DODColor.accent)
            Text("Summarizing…")
                .dodFont(DODType.body)
                .foregroundStyle(DODColor.labelSecondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Summarizing")
    }
}

#Preview("Summary card: loaded") {
    SummaryCard(
        content: .loaded(text: "A quick, weeknight-friendly cast-iron recipe with simple pantry ingredients."),
        onClose: {}
    )
    .padding()
}

#Preview("Summary card: loading") {
    SummaryCard(content: .loading, onClose: {}).padding()
}

#Preview("Summary card: not found") {
    SummaryCard(content: .notFound, onClose: {}).padding()
}
