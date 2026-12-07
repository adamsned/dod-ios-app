import DODDesignSystem
import SwiftUI

/// DUT-2945 — the recipe-detail Share menu. Opened by the single toolbar Share
/// glyph; the user picks WHAT to share (``RecipeShareOption``). Picking a row
/// reports it and dismisses; the host then opens the system share sheet (from
/// this sheet's `onDismiss`, so the two presentations never collide), where the
/// user picks WHERE to send it.
///
/// Styling follows the package's other sheets (`SummarySheet`,
/// `AskRecipeSheet`): an inline title, one top-right Done, rows on a
/// ``DODColor/surfaceElevated`` card with ``DODRadius/standard`` corners.
struct RecipeShareMenuSheet: View {

    let options: [RecipeShareOption]
    /// Called with the picked option, just before the sheet dismisses itself.
    let onSelect: (RecipeShareOption) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                optionsCard
                    .padding(DODSpacing.lg)
            }
            .background(DODColor.surface)
            .navigationTitle("Share Recipe")
            .dodInlineNavTitle()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .tint(DODColor.accent)
                        .accessibilityIdentifier("dod.detail.share.done")
                }
            }
        }
        .presentationDetents([.medium])
        .accessibilityIdentifier("dod.detail.share.sheet")
    }

    private var optionsCard: some View {
        VStack(spacing: 0) {
            ForEach(Array(options.enumerated()), id: \.element) { index, option in
                if index > 0 {
                    Divider()
                        .padding(.leading, DODSpacing.md + Self.iconWidth + DODSpacing.md)
                }
                row(option)
            }
        }
        .background(DODColor.surfaceElevated)
        .clipShape(RoundedRectangle(cornerRadius: DODRadius.standard, style: .continuous))
    }

    private static let iconWidth: CGFloat = 28

    private func row(_ option: RecipeShareOption) -> some View {
        Button {
            onSelect(option)
            dismiss()
        } label: {
            HStack(spacing: DODSpacing.md) {
                Image(systemName: option.systemImage)
                    .font(.title3)
                    .foregroundStyle(DODColor.accent)
                    .frame(width: Self.iconWidth)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: DODSpacing.xxs) {
                    Text(option.title)
                        .dodFont(DODType.bodyEmphasized)
                        .foregroundStyle(DODColor.label)
                    Text(option.subtitle)
                        .dodFont(DODType.detail)
                        .foregroundStyle(DODColor.labelSecondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
            }
            .padding(DODSpacing.md)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(option.accessibilityIdentifier)
    }
}
