import Foundation

/// DUT-2945 — WHAT the recipe-detail Share menu can share. The user picks one
/// in ``RecipeShareMenuSheet``; the system share sheet then picks WHERE.
///
/// Pure + Foundation-only so the option list, its ordering, and its copy are
/// L1-testable on the macOS `swift test` slice. Copy rules: Title Case titles,
/// sentence-case subtitles, no em dashes.
enum RecipeShareOption: String, CaseIterable, Identifiable, Sendable {
    /// The print-ready recipe PDF at the on-screen servings/units (DUT-1324).
    case recipePDF
    /// The branded PNG photo card (DUT-1634, `RecipeImageCardRenderer`).
    case photoCard
    /// The at-the-table QR tent card (DUT-977).
    case tentCard
    /// "Pass it down" hand-off text (DUT-968).
    case passItDown
    /// The recipe's web address.
    case link

    var id: String { rawValue }

    var title: String {
        switch self {
        case .recipePDF: "Recipe PDF"
        case .photoCard: "Photo Card"
        case .tentCard: "Table Tent Card"
        case .passItDown: "Pass It Down"
        case .link: "Link"
        }
    }

    var subtitle: String {
        switch self {
        case .recipePDF: "A print-ready copy at your servings"
        case .photoCard: "A picture card with a QR code to the recipe"
        case .tentCard: "A folding card guests scan at the table"
        case .passItDown: "Hand the recipe down to family as text"
        case .link: "The recipe's web address"
        }
    }

    var systemImage: String {
        switch self {
        case .recipePDF: "doc.richtext"
        case .photoCard: "photo"
        case .tentCard: "qrcode"
        case .passItDown: "person.2"
        case .link: "link"
        }
    }

    var accessibilityIdentifier: String { "dod.detail.share.option.\(rawValue)" }

    /// The rows the Share menu shows, in order. The Recipe PDF leads by
    /// default; when the user's Settings share format is the image card
    /// (DUT-1634, ``RecipeDetailView/prefersImageCard(_:)``) the Photo Card
    /// leads instead. Every option is always offered.
    static func options(prefersImageCard: Bool) -> [RecipeShareOption] {
        let lead: [RecipeShareOption] = prefersImageCard ? [.photoCard, .recipePDF] : [.recipePDF, .photoCard]
        return lead + [.tentCard, .passItDown, .link]
    }
}

/// DUT-2945 — the Share menu's presentation state, one `@State` on
/// ``RecipeDetailView`` (that file is at the SwiftLint length cap).
struct RecipeShareMenuState {
    /// Drives the ``RecipeShareMenuSheet``.
    var isPresented = false
    /// The option picked in the menu, run from the menu's `onDismiss` so the
    /// system share sheet only presents once the menu is fully gone.
    var pending: RecipeShareOption?
    /// Non-nil drives the system share sheet over the recipe link.
    var link: SharedLinkItem?
}

/// Identifiable box driving the "Link" share `.sheet(item:)`.
struct SharedLinkItem: Identifiable {
    let id = UUID()
    let url: URL
}
