import Foundation

extension RecipeDetailRatingsSection {

    /// One `RelativeDateTimeFormatter` shared across every comment row rather
    /// than allocated per call (mirrors `PublishedDateCaption` /
    /// `FractionRenderer.fallbackFormatter`). `RelativeDateTimeFormatter` is
    /// expensive to build, and `relativeDateString(_:)` runs once per row on
    /// every render of the thread. `unitsStyle = .full` set once here.
    private static let relativeDateFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter
    }()

    /// Cheap relative-date string shared by every row. Uses the shared
    /// ``relativeDateFormatter`` so output respects the device locale
    /// (e.g. "il y a 3 jours" on a French locale).
    static func relativeDateString(_ date: Date) -> String {
        relativeDateFormatter.localizedString(for: date, relativeTo: .now)
    }
}
