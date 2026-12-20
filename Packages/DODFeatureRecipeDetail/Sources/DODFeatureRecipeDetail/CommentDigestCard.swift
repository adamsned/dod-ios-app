import DODDesignSystem
import DODIntelligence
import SwiftUI

/// DUT-1915: the community wisdom digest, once it has been generated.
struct CommentDigestLoadedCard: View {
    let digest: CommentDigest

    var body: some View {
        VStack(alignment: .leading, spacing: DODSpacing.xs) {
            Label("What readers say", systemImage: "sparkles")
                .dodFont(DODType.heading)
                .foregroundStyle(DODColor.label)
                .accessibilityAddTraits(.isHeader)
            if !digest.summary.isEmpty {
                Text(digest.summary)
                    .dodFont(DODType.body)
                    .foregroundStyle(DODColor.label)
                    .fixedSize(horizontal: false, vertical: true)
            }
            section("Tips", digest.tips)
            section("Gotchas", digest.gotchas)
            Text("Summarized on-device from reader comments.")
                .dodFont(DODType.caption)
                .foregroundStyle(DODColor.labelSecondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(DODSpacing.md)
        .background(
            DODColor.surfaceElevated,
            in: RoundedRectangle(cornerRadius: DODRadius.standard, style: .continuous)
        )
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("commentDigestCard")
    }

    /// Rows are keyed by position because the model can repeat a line.
    @ViewBuilder
    private func section(_ title: String, _ lines: [String]) -> some View {
        if !lines.isEmpty {
            Text(title)
                .dodFont(DODType.detail.weight(.semibold))
                .foregroundStyle(DODColor.label)
                .accessibilityAddTraits(.isHeader)
            ForEach(Array(lines.enumerated()), id: \.offset) { entry in
                Text("• \(entry.element)")
                    .dodFont(DODType.body)
                    .foregroundStyle(DODColor.label)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

#Preview("Comment digest: loaded") {
    CommentDigestLoadedCard(digest: .canned).padding()
}
