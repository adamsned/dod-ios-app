import Foundation

/// Pure diff between the WP posts a poll just fetched and the highest post
/// id this install has already notified about (DUT-938 — the background
/// trigger for new-post notifications; see `NewPostsPoller` in the App
/// target for the impure fetch/notify/persist shell around this).
///
/// No `UserDefaults`, no networking, no `UserNotifications` — just the
/// decision of *which* ids are new and what the next persisted watermark
/// should be, so the tricky "first run vs. steady state" logic is
/// unit-testable without mocking anything.
public enum NewPostsDiff {

    /// Decides which post ids are new since the last poll, and the
    /// watermark to persist for the next one.
    ///
    /// Ids do not say which post is newer: WordPress assigns them when the
    /// draft is created (DUT-3312). The page's publish-date order does.
    ///
    /// - Parameters:
    ///   - latestPostIDs: WP post ids from the just-fetched page, newest
    ///     published first.
    ///   - lastSeen: the newest post recorded by the previous poll, or `nil`
    ///     if this install has never polled.
    /// - Returns: `toNotify`, the distinct ids published after `lastSeen`,
    ///   newest first (empty on the first poll); `newLastSeen`, the newest
    ///   post now (unchanged for an empty page).
    ///
    /// When `lastSeen` is no longer on the page (unpublished, or more than a
    /// page of new posts) only ids above it count as new.
    public static func resolve(
        latestPostIDs: [Int],
        lastSeen: Int?
    ) -> (toNotify: [Int], newLastSeen: Int?) {
        guard let newest = latestPostIDs.first else {
            return ([], lastSeen)
        }
        guard let lastSeen else {
            return ([], newest)
        }
        let after: [Int]
        if let index = latestPostIDs.firstIndex(of: lastSeen) {
            after = Array(latestPostIDs[..<index])
        } else {
            after = latestPostIDs.filter { $0 > lastSeen }
        }
        var seen = Set<Int>()
        return (after.filter { seen.insert($0).inserted }, newest)
    }
}
