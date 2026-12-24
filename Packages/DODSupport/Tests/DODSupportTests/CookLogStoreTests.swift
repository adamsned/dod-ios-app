import Foundation
import Testing

@testable import DODSupport

@Suite("CookLogStore") struct CookLogStoreTests {

    private static func freshDefaults() throws -> UserDefaults {
        let name = "dod.widget.cookLog.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func recordThenReadRoundTrips() throws {
        let store = WidgetSnapshotStore(defaults: try Self.freshDefaults())
        let when = Date(timeIntervalSince1970: 1_700_000_000)
        store.recordCook(at: when)
        #expect(store.readCookDates() == [when])
    }

    @Test func oldEventsArePruned() throws {
        let store = WidgetSnapshotStore(defaults: try Self.freshDefaults())
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let old = now.addingTimeInterval(-400 * 86_400)
        store.recordCook(at: old)
        store.recordCook(at: now)
        #expect(store.readCookDates() == [now])
    }

    @Test func emptyStoreGivesEmptyStats() throws {
        let store = WidgetSnapshotStore(defaults: try Self.freshDefaults())
        #expect(store.readCookStreakStats() == .empty)
    }

    private static var utcCalendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }

    /// Noon UTC on the given 2026 date (2026-11-02 is a Monday, 2026-10-30 a Friday).
    private static func noon(month: Int = 11, day: Int) throws -> Date {
        try #require(utcCalendar.date(from: DateComponents(year: 2026, month: month, day: day, hour: 12)))
    }

    @Test func statsReflectRecordedCooks() throws {
        let store = WidgetSnapshotStore(defaults: try Self.freshDefaults())
        let tuesday = try Self.noon(day: 3)
        let wednesday = try Self.noon(day: 4)
        store.recordCook(at: tuesday, calendar: Self.utcCalendar)
        store.recordCook(at: wednesday, calendar: Self.utcCalendar)
        let stats = store.readCookStreakStats(now: wednesday, calendar: Self.utcCalendar)
        #expect(stats.hasAnyCooks)
        #expect(stats.streakDays == 2)
        #expect(stats.cooksThisWeek == 2)
    }

    @Test func missedDayBreaksTheStreak() throws {
        let store = WidgetSnapshotStore(defaults: try Self.freshDefaults())
        let monday = try Self.noon(day: 2)
        let wednesday = try Self.noon(day: 4)
        store.recordCook(at: monday, calendar: Self.utcCalendar)
        store.recordCook(at: wednesday, calendar: Self.utcCalendar)
        let thursday = try Self.noon(day: 5)
        let stats = store.readCookStreakStats(now: thursday, calendar: Self.utcCalendar)
        #expect(stats.streakDays == 1)
        #expect(stats.cooksThisWeek == 2)
    }

    @Test func lastWeekCookIsNotThisWeek() throws {
        let store = WidgetSnapshotStore(defaults: try Self.freshDefaults())
        let lastFriday = try Self.noon(month: 10, day: 30)
        let wednesday = try Self.noon(day: 4)
        store.recordCook(at: lastFriday, calendar: Self.utcCalendar)
        store.recordCook(at: wednesday, calendar: Self.utcCalendar)
        let stats = store.readCookStreakStats(now: wednesday, calendar: Self.utcCalendar)
        #expect(stats.hasAnyCooks)
        #expect(stats.streakDays == 1)
        #expect(stats.cooksThisWeek == 1)
    }

    // DUT-3391: Cook Mode and the Cooking Journal can both report one cook.
    @Test func finishedCookReportedTwiceWithinTenMinutesCountsOnce() throws {
        let store = WidgetSnapshotStore(defaults: try Self.freshDefaults())
        let first = Date(timeIntervalSince1970: 1_800_000_000)
        store.recordFinishedCook(at: first)
        store.recordFinishedCook(at: first.addingTimeInterval(599))
        store.recordFinishedCook(at: first.addingTimeInterval(-599))
        #expect(store.readCookDates() == [first])
    }

    @Test func finishedCooksTenMinutesApartBothCount() throws {
        let store = WidgetSnapshotStore(defaults: try Self.freshDefaults())
        let first = Date(timeIntervalSince1970: 1_800_000_000)
        let second = first.addingTimeInterval(600)
        store.recordFinishedCook(at: first)
        store.recordFinishedCook(at: second)
        #expect(store.readCookDates() == [first, second])
    }
}
