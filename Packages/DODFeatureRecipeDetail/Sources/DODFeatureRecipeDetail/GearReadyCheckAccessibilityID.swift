/// DUT-2965 — the stable accessibility identifiers UI tests use to drive the
/// pre-Cook-Mode Gear Check sheet (DUT-984). A recipe that lists equipment opens
/// this sheet before Cook Mode, so a test taps Start Cooking by identifier.
enum GearReadyCheckAccessibilityID {
    /// The "Start Cooking" toolbar button.
    static let start = "gear-check-start"
    /// The "Cancel" toolbar button.
    static let cancel = "gear-check-cancel"
}
