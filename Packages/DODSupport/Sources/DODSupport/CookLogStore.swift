import Foundation

#if canImport(WidgetKit)
import WidgetKit
#endif

public enum CookLogConfig {
    public static let userDefaultsKey = "dod.widget.cookLog.v1"
    /// Keep ~1 year of events so the file stays tiny.
    public static let retentionDays = 366
}

extension WidgetSnapshotStore {
    public func readCookDates() -> [Date] {
        (defaults.array(forKey: CookLogConfig.userDefaultsKey) as? [Double] ?? [])
            .map { Date(timeIntervalSince1970: $0) }
    }

    /// Appends `date` to the persisted cook log.
    public func recordCook(at date: Date = Date(), calendar: Calendar = .current) {
        var dates = readCookDates()
        dates.append(date)
        if let cutoff = calendar.date(byAdding: .day, value: -CookLogConfig.retentionDays, to: date) {
            dates = dates.filter { $0 >= cutoff }
        }
        defaults.set(dates.map { $0.timeIntervalSince1970 }, forKey: CookLogConfig.userDefaultsKey)
    }

    /// Records a finished cook and redraws the Cook Streak widget. Cook Mode and the Cooking Journal can both
    /// report the same cook, so a second report within 10 minutes is ignored.
    public func recordFinishedCook(at date: Date = Date()) {
        guard !readCookDates().contains(where: { abs(date.timeIntervalSince($0)) < 600 }) else { return }
        recordCook(at: date)
        #if canImport(WidgetKit)
        WidgetCenter.shared.reloadTimelines(ofKind: "CookStreakWidget")
        #endif
    }

    public func readCookStreakStats(now: Date = Date(), calendar: Calendar = .current) -> CookStreakStats {
        CookStreakStats.compute(cookDates: readCookDates(), now: now, calendar: calendar)
    }
}
