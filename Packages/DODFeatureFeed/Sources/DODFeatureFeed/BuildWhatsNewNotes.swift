import DODNetworking
import Foundation

/// DUT-3037 — this tester build's "What's New" items, read from the `WhatsNew.json` the release workflow writes.
public enum BuildWhatsNewNotes {
    public static let fileName = "WhatsNew"
    public static let overrideKey = "DOD_WHATS_NEW_JSON"
    static let maxItemLength = 140

    /// Items for this build. The env override wins (E2E hook); a missing file gives `[]`.
    public static func load(
        bundle: Bundle = .main,
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) -> [String] {
        if let override = environment[overrideKey] { return parse(Data(override.utf8)) }
        guard let url = bundle.url(forResource: fileName, withExtension: "json") else { return [] }
        return parse(try? Data(contentsOf: url))
    }

    /// The newest release the sheet shows: this build's items. Nil when there is nothing to show.
    public static func release(version: String, items: [String]) -> ChangelogRelease? {
        guard !items.isEmpty else { return nil }
        return ChangelogRelease(version: version, title: "What's new in this build", bullets: items)
    }

    /// The release to show now: only on the first launch of a new build, and only when it has items.
    public static func pendingRelease(
        version: String,
        build: String,
        defaults: UserDefaults = .standard,
        items: [String]
    ) -> ChangelogRelease? {
        guard WhatsNewGate.claimNewBuild(currentBuild: build, defaults: defaults) else { return nil }
        return release(version: version, items: items)
    }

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
