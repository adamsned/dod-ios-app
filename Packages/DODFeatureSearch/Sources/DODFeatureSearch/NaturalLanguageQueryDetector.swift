import Foundation

/// DUT-1027: decides whether a query is natural-language enough to try the
/// on-device semantic path. Pure; no I/O.
public enum NaturalLanguageQueryDetector {
    /// Connective words that signal a described need rather than a keyword.
    static let connectives: Set<String> = [
        "something", "with", "without", "for", "that", "on", "in", "a", "the", "to", "under", "like",
    ]

    public static func isNaturalLanguage(_ query: String) -> Bool {
        let words = query.lowercased()
            .split { !$0.isLetter && $0 != "'" }
            .map(String.init)
        if words.count >= 4 { return true }
        return words.count == 3 && words.contains { connectives.contains($0) }
    }
}
