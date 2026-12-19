import Foundation

/// DUT-3101: one recipe (or article) in the on-device search catalog.
///
/// The catalog is the whole site's searchable surface, fetched once in a few
/// slim REST pages (posts with `_fields` plus the WPRM recipe cards) and kept on
/// disk, so Search can answer every keystroke locally instead of asking
/// WordPress for full post bodies each time (7 to 10 s and ~11 MB per query
/// before this). `item` is the same list-row projection every other screen
/// shows; the remaining fields are the extra text Search matches against.
public struct SearchCatalogEntry: Sendable, Hashable, Codable {
    /// The list-row projection shown in results (post id, title, excerpt, image).
    public let item: RecipeListItem
    /// Ingredient names from the WPRM card ("whole milk", "unsalted butter").
    public let ingredients: [String]
    /// WPRM course tags ("Dessert", "Main Course", "Breakfast").
    public let courses: [String]
    /// WPRM cuisine tags ("Italian", "Mexican Fusion").
    public let cuisines: [String]
    /// WPRM keyword + diet tags ("weeknight dinner", "Gluten Free").
    public let keywords: [String]
    /// The WPRM card's plain-text summary (often richer than the excerpt).
    public let summary: String
    /// WPRM total time in minutes, when the card states one.
    public let totalMinutes: Int?

    public init(
        item: RecipeListItem,
        ingredients: [String] = [],
        courses: [String] = [],
        cuisines: [String] = [],
        keywords: [String] = [],
        summary: String = "",
        totalMinutes: Int? = nil
    ) {
        self.item = item
        self.ingredients = ingredients
        self.courses = courses
        self.cuisines = cuisines
        self.keywords = keywords
        self.summary = summary
        self.totalMinutes = totalMinutes
    }
}
