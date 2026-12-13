#if DEBUG
import Foundation

/// Made-up entries for the fixture launch arguments. Deterministic: the same
/// `now` and calendar always give the same entries.
nonisolated enum FixtureData {

    /// One day's entries in the repeating pattern.
    private struct Slot {
        let type: StoolType
        let hour: Int
        let minute: Int
    }

    /// Repeats every eight days, so it drifts through the week. Uses all
    /// seven types and leaves two days in eight empty.
    private static let pattern: [[Slot]] = [
        [Slot(type: .type4, hour: 7, minute: 40)],
        [],
        [Slot(type: .type3, hour: 8, minute: 15), Slot(type: .type5, hour: 19, minute: 30)],
        [Slot(type: .type1, hour: 9, minute: 5)],
        [Slot(type: .type4, hour: 7, minute: 20)],
        [],
        [Slot(type: .type6, hour: 6, minute: 50), Slot(type: .type7, hour: 13, minute: 10)],
        [Slot(type: .type2, hour: 21, minute: 45)],
    ]

    /// Two entries today (when the day is old enough to hold them) and zero,
    /// one or two for each of the 90 days before. None is later than `now`.
    static func entries(now: Date, calendar: Calendar = .current) -> [Entry] {
        var entries: [Entry] = []
        let startOfToday = calendar.startOfDay(for: now)

        let today: [(type: StoolType, secondsAgo: TimeInterval)] = [
            (.type4, 30 * 60),
            (.type2, 3 * 60 * 60),
        ]
        for item in today {
            let date = now.addingTimeInterval(-item.secondsAgo)
            if date >= startOfToday {
                entries.append(Entry(date: date, stoolType: item.type))
            }
        }

        for daysAgo in 1...90 {
            guard let day = calendar.date(byAdding: .day, value: -daysAgo, to: startOfToday) else { continue }
            for slot in pattern[daysAgo % pattern.count] {
                guard let date = calendar.date(bySettingHour: slot.hour, minute: slot.minute, second: 0, of: day),
                      date < startOfToday else { continue }
                entries.append(Entry(date: date, stoolType: slot.type))
            }
        }
        return entries
    }
}
#endif
