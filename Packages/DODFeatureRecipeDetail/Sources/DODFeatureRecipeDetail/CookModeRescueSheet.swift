import DODDesignSystem
import DODSupport
import SwiftUI

/// DUT-970 — in-cook mistake recovery. Presented as a sheet over Cook Mode.
///
/// DUT-2946 — app-standard sheet: a small inline nav title, a single trailing
/// Done, and an inset-grouped list on `surfaceElevated` rows. Tapping a problem
/// expands its fix right under the row (one open at a time), so the answer is
/// on screen even at the medium detent.
struct CookModeRescueSheet: View {
    let heatProfile: RecipeHeatProfile.Derived?
    @State private var selected: CastIronRescue.Problem?
    @Environment(\.dismiss) private var dismiss

    /// Inline nav title (Title Case, CL-305).
    nonisolated static let navigationTitle = "Cast-Iron Rescue"
    /// Sentence-case hint under the problem list.
    nonisolated static let footerText = "Tap what's happening for a quick fix."

    /// Accordion rule: tapping the open problem closes it; any other opens it.
    nonisolated static func toggled(
        _ current: CastIronRescue.Problem?,
        tapping problem: CastIronRescue.Problem
    ) -> CastIronRescue.Problem? {
        current == problem ? nil : problem
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(CastIronRescue.Problem.allCases) { problem in
                        problemRow(problem)
                        if selected == problem { detail(for: problem) }
                    }
                } footer: {
                    Text(Self.footerText)
                        .dodFont(DODType.caption)
                        .foregroundStyle(DODColor.labelSecondary)
                }
                .listRowBackground(DODColor.surfaceElevated)
            }
            .scrollContentBackground(.hidden)
            .background(DODColor.surface)
            .rescueInsetGroupedListStyle()
            .navigationTitle(Self.navigationTitle)
            .dodInlineNavTitle()
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .tint(DODColor.accent)
                        .accessibilityIdentifier("cook-mode-rescue-done")
                }
            }
        }
    }

    private func problemRow(_ problem: CastIronRescue.Problem) -> some View {
        let isOpen = selected == problem
        return Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                selected = Self.toggled(selected, tapping: problem)
            }
        } label: {
            HStack(spacing: DODSpacing.sm) {
                Text(problem.title)
                    .dodFont(DODType.body)
                    .foregroundStyle(DODColor.label)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.down")
                    .dodFont(DODType.caption)
                    .foregroundStyle(DODColor.labelSecondary)
                    .rotationEffect(.degrees(isOpen ? 180 : 0))
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(isOpen ? "Expanded" : "Collapsed")
        .accessibilityIdentifier("cook-mode-rescue-\(problem.rawValue)")
    }

    private func detail(for problem: CastIronRescue.Problem) -> some View {
        let rescue = CastIronRescue.rescue(for: problem)
        return VStack(alignment: .leading, spacing: DODSpacing.xs) {
            Text(rescue.reassurance)
                .dodFont(DODType.bodyEmphasized)
                .foregroundStyle(DODColor.label)
            ForEach(Array(rescue.steps.enumerated()), id: \.offset) { index, step in
                Text("\(index + 1). \(step)")
                    .dodFont(DODType.body)
                    .foregroundStyle(DODColor.label)
            }
            if let tip = CastIronRescue.heatTip(for: problem, profile: heatProfile) {
                Label {
                    Text(tip)
                        .dodFont(DODType.detail)
                        .foregroundStyle(DODColor.labelSecondary)
                } icon: {
                    Image(systemName: "thermometer.medium")
                        .foregroundStyle(DODColor.accent)
                }
                .padding(.top, DODSpacing.xxs)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, DODSpacing.xs)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("cook-mode-rescue-detail")
    }
}

extension View {
    /// `.insetGrouped` is iOS-only; the macOS L1 test host gets the default style.
    @ViewBuilder
    fileprivate func rescueInsetGroupedListStyle() -> some View {
        #if os(iOS)
        listStyle(.insetGrouped)
        #else
        self
        #endif
    }
}
