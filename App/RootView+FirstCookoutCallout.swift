import DODDesignSystem
import DODFeatureFeed
import DODSupport
import SwiftUI

/// The First Cookout nudge: a slim ``TabBarCallout`` floating just above the
/// bottom tab bar, its tail pointing down at the **Tools** tab.
///
/// **Why it lives on `RootView` and not `FeedView`.** DUT-571 shipped this nudge
/// as an inline hero card at the top of the Feed. Two problems: it was too big,
/// and being inside the scroll content it pushed the feed down for every
/// un-graduated cook. The replacement must (a) overlay rather than displace, and
/// (b) point at the Tools tab button — which `FeedView` doesn't own, because the
/// tab bar belongs to `RootView.phoneTabs`. Both requirements put the host here,
/// at the app shell, above the `TabView`.
///
/// **iPhone only, by construction.** `RootView` renders `phoneTabs` (a `TabView`
/// with a bottom tab bar) only in compact width; the regular-width iPad layout is
/// `iPadSplit`, a `NavigationSplitView` whose tabs are SIDEBAR ROWS — there is no
/// bottom tab bar there for a tail to point at. So the overlay is attached to
/// `phoneTabs` only, and the "does the tail line up on iPad?" question dissolves:
/// iPad simply never shows it. iPad users still reach the flow from the Tools
/// sidebar row and the hub's own First Cookout card.
extension RootView {

    /// The tail's horizontal aim, as a fraction of the tab bar's full width.
    ///
    /// A tab bar distributes its items evenly, so item `i` of `n` is centered at
    /// `(i + 0.5) / n`. Both numbers are derived from ``AppTab/allCases`` — the
    /// single source of truth for tab-bar order — so adding, removing, or
    /// reordering a tab re-aims the tail automatically instead of stranding a
    /// hard-coded offset. Falls back to dead center if `.cookingTools` somehow
    /// isn't in `allCases` (unreachable; keeps this total).
    ///
    /// See ``TabBarCallout/tailCenterFraction`` for the accuracy this buys: the
    /// error is `(fraction - 0.5) * 2m` for a tab bar inset `m` per side, which
    /// for the Tools tab (3rd of 4 → 0.625) is a few points against a ~90pt slot.
    static var toolsTabTailFraction: CGFloat {
        let tabs = AppTab.allCases
        guard let index = tabs.firstIndex(of: .cookingTools), !tabs.isEmpty else { return 0.5 }
        return (CGFloat(index) + 0.5) / CGFloat(tabs.count)
    }

    /// DUT-2944 — the spacing between neighbouring tab items on iOS 26's
    /// floating tab bar, in points. That bar is a capsule sized to its items and
    /// centered on screen, so (unlike the old edge-to-edge bar) an item's distance
    /// from the screen's center is the same on every iPhone width. Measured on the
    /// iPhone 17 Pro and 17 Pro Max simulators (iOS 27): Recipes, Saved, and Tools
    /// sit ~86pt apart.
    static let floatingTabItemPitch: CGFloat = 86

    /// DUT-2944 — where the tail aims on iOS 26+, in points from the screen's
    /// center: item `i` of `n` sits `(i - (n - 1) / 2)` pitches off center
    /// (Tools, 3rd of 3, is one pitch right). Derived from ``AppTab/allCases``
    /// like the fraction, so reordering tabs re-aims it.
    static var toolsTabTailOffset: CGFloat {
        let tabs = AppTab.allCases
        guard let index = tabs.firstIndex(of: .cookingTools) else { return 0 }
        return (CGFloat(index) - CGFloat(tabs.count - 1) / 2) * floatingTabItemPitch
    }

    /// The center offset on iOS 26+ (floating tab bar); `nil` before that, where
    /// the edge-to-edge bar makes ``toolsTabTailFraction`` exact.
    static var toolsTabTailOffsetIfFloating: CGFloat? {
        if #available(iOS 26.0, *) { return toolsTabTailOffset }
        return nil
    }

    /// The dismissal as the gate should see it.
    ///
    /// `-DODForceFirstCookoutCallout` (see ``DODEnvironment/forceFirstCookoutCallout``)
    /// ignores the PERSISTED dismissal so this once-per-install nudge can be reviewed
    /// or UI-tested on a device that already dismissed it — including every long-lived
    /// dev simulator, which dismissed the DUT-571 hero whose key this inherits, and so
    /// would otherwise render nothing forever. The override is in-memory: it never
    /// writes the persisted flag, so a tester's real state survives untouched and a
    /// production launch (no flag) always honours a genuine dismissal.
    ///
    /// It re-arms the nudge at LAUNCH; it does not pin it on screen. An X tap in the
    /// session still hides it (via ``firstCookoutCalloutDismissedThisSession``), so
    /// the flag can't mask a broken dismiss button — which is exactly what an earlier
    /// draft of it did, until `test_dismissHidesTheCallout` caught it.
    var firstCookoutCalloutIsDismissed: Bool {
        guard DODEnvironment.forceFirstCookoutCallout else { return firstCookoutCalloutDismissed }
        return firstCookoutCalloutDismissedThisSession
    }

    /// The overlay itself.
    ///
    /// **Feed-only, and above the tab bar, both structurally.** `phoneTabs`
    /// attaches this via `.overlay(alignment: .bottom)` to the `.feed` tab's
    /// `TabStack` — i.e. INSIDE the `TabView`, on one tab. That buys two
    /// properties for free rather than by arithmetic:
    ///
    /// 1. It renders only when the Feed tab is showing, so a tail aimed at Tools
    ///    can never float over Saved or Search.
    /// 2. A `TabView` child's bottom safe-area inset is exactly the tab bar, and
    ///    overlays honour their host's safe area, so `.bottom` lands the bubble
    ///    just ABOVE the tab bar (never under it) with no hard-coded bar height.
    ///
    /// And being an overlay, it never participates in the feed's layout — the feed
    /// scrolls underneath it, which is the whole point of the redesign.
    @ViewBuilder
    var firstCookoutCallout: some View {
        if FirstCookoutCalloutGate.shouldShow(
            cookStateLoaded: firstCookoutCookStateLoaded,
            nextRung: firstCookoutNextRung,
            dismissed: firstCookoutCalloutIsDismissed
        ) {
            TabBarCallout(
                message: "New to cast iron? Your First Cookout starts here.",
                // Echoes the Tools tab's own glyph, tying the bubble to the tab
                // its tail points at. Burnt orange on the icon only.
                systemImage: "frying.pan.fill",
                tailCenterFraction: Self.toolsTabTailFraction,
                tailCenterOffset: Self.toolsTabTailOffsetIfFloating,
                accessibilityID: "first-cookout-callout",
                dismissAccessibilityID: "first-cookout-callout-dismiss",
                activateActionName: "Open Your First Cookout",
                onActivate: {
                    // The same path the retired hero's primary CTA took.
                    route(toHubTool: .firstCookout(scrollToDumpCakes: false))
                },
                onDismiss: {
                    // Persist (the production behaviour) AND record it for this
                    // session, so the X also works under `-DODForceFirstCookoutCallout`,
                    // which ignores the persisted flag.
                    firstCookoutCalloutDismissed = true
                    firstCookoutCalloutDismissedThisSession = true
                }
            )
            // Gated on Reduce Motion — with it on, the callout just appears.
            .transition(reduceMotion ? .identity : .opacity.combined(with: .scale(scale: 0.96)))
        }
    }

    /// Load the cook's real next rung. Mirrors the hero's `loadFirstCookoutHeroState()`
    /// semantics exactly: read the logged cooks from the SAME `cookLogs()` seam the
    /// Feed and the hub use, derive the next un-cooked rung, then flip the loaded
    /// flag so the callout can't flash a stale rung 1 mid-load. A failure yields an
    /// empty set (a brand-new cook), which seeds rung 1; fully graduated → `nil` →
    /// stays hidden. Runs in its own `.task` so it never blocks the shell's launch.
    func loadFirstCookoutCalloutState() async {
        let logs = (try? await dependencies.feedDependencies().cookLogs()) ?? []
        firstCookoutNextRung = FirstCookoutCalloutGate.nextRung(from: logs)
        firstCookoutCookStateLoaded = true
    }
}
