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
