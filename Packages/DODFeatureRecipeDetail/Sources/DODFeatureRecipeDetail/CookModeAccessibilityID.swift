/// DUT-2950 — the stable accessibility identifiers UI tests use to find Cook
/// Mode's step navigation and step counter. There is one identifier per logical
/// control. The expanded transport and the collapsed mini nav show the same
/// Previous / Next buttons (DUT-1392), so both carry the same identifier and a
/// test finds them whether or not the panel has auto-minimized.
enum CookModeAccessibilityID {
    /// The Next Step button (expanded transport and collapsed mini nav).
    static let nextStep = "cook-mode-next"
    /// The Previous Step button (expanded transport and collapsed mini nav).
    static let previousStep = "cook-mode-previous"
    /// The "Step X of Y" counter beside the progress bar.
    static let stepCounter = "cook-mode-step-counter"
}
