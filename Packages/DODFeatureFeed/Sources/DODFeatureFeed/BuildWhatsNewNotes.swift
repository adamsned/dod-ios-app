import DODNetworking
import Foundation

/// DUT-3037 — this tester build's "What's New" items, read from the `WhatsNew.json` the release workflow writes.
public enum BuildWhatsNewNotes {
    public static let fileName = "WhatsNew"
    public static let overrideKey = "DOD_WHATS_NEW_JSON"
    static let maxItemLength = 140

    /// A JSON array of strings -> clean items. Nil, empty, `[]` or bad JSON gives `[]` (never throws).
    public static func parse(_ data: Data?) -> [String] {
        guard let data, let items = try? JSONDecoder().decode([String].self, from: data) else { return [] }
        return
            items
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .map { String($0.prefix(maxItemLength)) }
    }
}
