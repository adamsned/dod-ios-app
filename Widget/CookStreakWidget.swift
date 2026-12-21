import DODDesignSystem
import DODSupport
import SwiftUI
import WidgetKit

/// "Cook Streak" — small + medium home-screen widget showing the current
/// cooking streak and this week's cooks (DUT-169). Registered in
/// ``DODAppWidgetBundle`` by a later part of the ticket.
struct CookStreakWidget: Widget {

    /// Matched verbatim by the app's WidgetCenter.reloadTimelines(ofKind:) call.
    static let kind = "CookStreakWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: CookStreakTimelineProvider()) { entry in
            CookStreakWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    DODColor.surfaceElevated
                }
                .dodWidgetSeasonedCastIron()
        }
        .configurationDisplayName("Cook Streak")
        .description("Your cooking streak and this week's cooks.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

/// Chooses the empty, small or medium streak card for the entry's family.
struct CookStreakWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: CookStreakEntry

    var body: some View {
        Group {
            if !entry.stats.hasAnyCooks {
                WidgetCard.StreakEmpty()
            } else if family == .systemMedium {
                WidgetCard.StreakMedium(
                    streak: entry.stats.streakDays,
                    weekDots: entry.stats.weekDots,
                    cooksThisWeek: entry.stats.cooksThisWeek
                )
            } else {
                WidgetCard.StreakSmall(streak: entry.stats.streakDays)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilitySummary)
        // Reuses the existing bare `dod://journal` route (WidgetDeepLinkParser ->
        // .cookingTool(.cookingJournal)), so no parser or router change is needed.
        .widgetURL(URL(string: "dod://journal"))
    }

    private var accessibilitySummary: String {
        guard entry.stats.hasAnyCooks else {
            return "No cooks yet. Open your cooking journal."
        }
        return "\(entry.stats.streakDays) day cook streak, \(entry.stats.cooksThisWeek) cooks this week"
    }
}
