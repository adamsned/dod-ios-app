import DODDesignSystem
import SwiftUI

// DUT-2947 — once the hero scrolls away, the step content ("Ask the Recipe",
// "Something not going right?", the step text) used to slide up underneath the
// floating back + ingredients buttons. A surface-colored backdrop now fades in
// behind those buttons as the hero's bottom edge reaches them, so content
// disappears before it gets there. It stays invisible while the hero photo is
// under the buttons (the hero's own blur strip handles legibility there).

extension CookModeView {

    /// Tracks the hero's bottom edge (global coordinates) into ``heroBottomY``.
    func trackingHeroBottom<Content: View>(_ hero: Content) -> some View {
        hero.onGeometryChange(for: CGFloat.self) { proxy in
            proxy.frame(in: .global).maxY
        } action: { newValue in
            heroBottomY = newValue
        }
    }

    /// Height of the floating control row (44pt tap targets + its top padding).
    nonisolated static let topBarHeight: CGFloat = 44 + DODSpacing.xs

    /// Distance over which the backdrop fades in as the hero scrolls up.
    nonisolated static let topFadeRamp: CGFloat = 40

    /// Backdrop opacity: 0 while the hero's bottom is well below the buttons,
    /// ramping to 1 as it reaches the bottom of the button row. Pure for tests.
    nonisolated static func topFadeOpacity(heroBottom: CGFloat, barBottom: CGFloat) -> Double {
        guard heroBottom.isFinite else { return 0 }
        let progress = (barBottom + topFadeRamp - heroBottom) / topFadeRamp
        return Double(min(max(progress, 0), 1))
    }

    /// The fading backdrop behind ``cookModeTopBar()``: solid `surface` down to
    /// the bottom of the buttons, then a short gradient to clear.
    func topFadeBackdrop(topInset: CGFloat) -> some View {
        let solidHeight = topInset + Self.topBarHeight
        let opacity = Self.topFadeOpacity(heroBottom: heroBottomY, barBottom: solidHeight)
        return VStack(spacing: 0) {
            DODColor.surface.frame(height: solidHeight)
            LinearGradient(
                colors: [DODColor.surface, DODColor.surface.opacity(0)],
                startPoint: .top,
                endPoint: .bottom
            )
            .frame(height: DODSpacing.lg)
        }
        .opacity(opacity)
        .ignoresSafeArea(.container, edges: .top)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
