import DODSupport
import Foundation
import WidgetKit

/// Single timeline entry shown by the cook-streak widget (DUT-169).
struct CookStreakEntry: TimelineEntry {

    /// Schedule slot WidgetKit hands to the view.
    let date: Date

    /// Streak and this-week stats to render.
    let stats: CookStreakStats

    /// WidgetKit gallery / redacted-preview entry with sample stats.
    static let placeholder = CookStreakEntry(
        date: Date(timeIntervalSince1970: 1_700_000_000),
        stats: CookStreakStats(
            streakDays: 3,
            weekDots: [true, true, false, true, false, false, false],
            cooksThisWeek: 3,
            hasAnyCooks: true
        )
    )
}

/// Reads the App-Group cook log and produces the cook-streak timeline.
struct CookStreakTimelineProvider {

    /// Nil when the App Group isn't provisioned; the widget then shows empty stats.
    private var store: WidgetSnapshotStore? {
        WidgetSnapshotStore()
    }

    private func currentEntry(_ now: Date = Date()) -> CookStreakEntry {
        CookStreakEntry(date: now, stats: store?.readCookStreakStats(now: now) ?? .empty)
    }
}

extension CookStreakTimelineProvider: TimelineProvider {

    func placeholder(in context: Context) -> CookStreakEntry {
        .placeholder
    }

    func getSnapshot(in context: Context, completion: @escaping (CookStreakEntry) -> Void) {
        let entry = currentEntry()
        completion(context.isPreview && !entry.stats.hasAnyCooks ? .placeholder : entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CookStreakEntry>) -> Void) {
        let now = Date()
        let midnight =
            Calendar.current.nextDate(
                after: now,
                matching: DateComponents(hour: 0, minute: 0),
                matchingPolicy: .nextTime
            ) ?? now.addingTimeInterval(3600)
        completion(Timeline(entries: [currentEntry(now)], policy: .after(midnight)))
    }
}
