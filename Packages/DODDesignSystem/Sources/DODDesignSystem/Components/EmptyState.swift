import SwiftUI

/// Reusable empty / error state. One title, one body line, an optional CTA.
///
/// Spec trace: spec.md CC-4 (error states), AC-1.5 (first-launch offline),
/// AC-2.5, AC-3.4, AC-5.8.
public struct EmptyState: View {

    public struct Action {
        public let title: String
        public let handler: @MainActor () -> Void

        public init(title: String, handler: @MainActor @escaping () -> Void) {
            self.title = title
            self.handler = handler
        }
    }

    public let systemImage: String
    public let title: String
    public let message: String
    public let action: Action?

    public init(
        systemImage: String = "tray",
        title: String,
        message: String,
        action: Action? = nil
    ) {
        self.systemImage = systemImage
        self.title = title
        self.message = message
        self.action = action
    }

    public var body: some View {
        // DUT-3373 — fall back to a ScrollView when the content is taller than the
        // space it is given (large Dynamic Type), so the CTA stays reachable.
        // Inside an existing ScrollView the vertical proposal is unbounded, so the
        // first child fits and the layout is unchanged.
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
        }
        // DUT-695 — cap the prose/CTA reading width BEFORE the infinity centering
        // so the content doesn't span the full iPad canvas. 420 is wider than the
        // iPhone content region, so compact layouts (and their L4 snapshots) stay
        // byte-identical; only wide (iPad) width is bounded + centered.
        .frame(maxWidth: 420)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        // US-43 Phase d (T-713) — warm cream backdrop for empty states, per
        // CL-110 ("softness when nothing is there"). This is the first view
        // consumer of `SurfaceWarm` (collapses to the elevated surface in dark).
        .background(DODColor.surfaceWarm)
    }

    private var content: some View {
        VStack(spacing: DODSpacing.md) {
            Image(systemName: systemImage)
                .font(.system(size: 48, weight: .light))
                .foregroundStyle(DODColor.labelSecondary)
                .accessibilityHidden(true)

            VStack(spacing: DODSpacing.xs) {
                Text(title)
                    .dodFont(DODType.displayMedium)
                    .foregroundStyle(DODColor.label)
                    .multilineTextAlignment(.center)

                Text(message)
                    .dodFont(DODType.body)
                    .foregroundStyle(DODColor.labelSecondary)
                    .multilineTextAlignment(.center)
            }

            if let action {
                Button(action: action.handler) {
                    Text(action.title)
                        .dodFont(DODType.bodyEmphasized)
                        .padding(.horizontal, DODSpacing.lg)
                        .padding(.vertical, DODSpacing.sm)
                }
                .dodProminentButton()
                .tint(DODColor.accent)
            }
        }
        .padding(DODSpacing.xl)
    }
}

#Preview("Empty list") {
    EmptyState(
        systemImage: "bookmark",
        title: "No saved recipes yet",
        message: "Tap the bookmark on any recipe to find it again later."
    )
}

#Preview("Error with retry") {
    EmptyState(
        systemImage: "wifi.slash",
        title: "You need internet",
        message: "Connect to load recipes the first time.",
        action: .init(title: "Retry") {}
    )
}
