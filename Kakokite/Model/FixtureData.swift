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
        var details = Details()
    }

    /// The optional details of one made-up entry; nil means not set.
    private struct Details {
        var urgency: Severity?
        var pain: Severity?
        var blood: Bool?
        var colour: StoolColour?
        var size: StoolSize?
        var durationMinutes: Int?
        var note: String?

        func entry(date: Date, type: StoolType) -> Entry {
            let entry = Entry(date: date, stoolType: type)
            entry.urgency = urgency
            entry.pain = pain
            entry.blood = blood
            entry.colour = colour
            entry.size = size
            entry.durationMinutes = durationMinutes
            entry.note = note
            return entry
        }
    }

    /// Repeats every eight days, so it drifts through the week. Uses all
    /// seven types and every detail, and leaves two days in eight empty.
    private static let pattern: [[Slot]] = [
        [Slot(type: .type4, hour: 7, minute: 40, details: Details(pain: Severity.none, blood: false))],
        [],
        [
            Slot(type: .type3, hour: 8, minute: 15, details: Details(colour: .darkBrown, size: .large)),
            Slot(type: .type5, hour: 19, minute: 30),
        ],
        [Slot(type: .type1, hour: 9, minute: 5, details: Details(pain: .severe, blood: true, durationMinutes: 12))],
        [Slot(type: .type4, hour: 7, minute: 20)],
        [],
        [
            Slot(type: .type6, hour: 6, minute: 50, details: Details(note: "After a late dinner")),
            Slot(type: .type7, hour: 13, minute: 10, details: Details(urgency: .severe, colour: .yellow, size: .small, durationMinutes: 2)),
        ],
        [Slot(type: .type2, hour: 21, minute: 45)],
    ]

    /// Two entries today (when the day is old enough to hold them) and zero,
    /// one or two for each of the 90 days before. None is later than `now`.
    static func entries(now: Date, calendar: Calendar = .current) -> [Entry] {
        var entries: [Entry] = []
        let startOfToday = calendar.startOfDay(for: now)

        let today: [(type: StoolType, secondsAgo: TimeInterval, details: Details)] = [
            (.type4, 30 * 60, Details()),
            (.type2, 3 * 60 * 60, Details(urgency: .mild, durationMinutes: 5)),
        ]
        for item in today {
            let date = now.addingTimeInterval(-item.secondsAgo)
            if date >= startOfToday {
                entries.append(item.details.entry(date: date, type: item.type))
            }
        }

        for daysAgo in 1...90 {
            guard let day = calendar.date(byAdding: .day, value: -daysAgo, to: startOfToday) else { continue }
            for slot in pattern[daysAgo % pattern.count] {
                guard let date = calendar.date(bySettingHour: slot.hour, minute: slot.minute, second: 0, of: day),
                      date < startOfToday else { continue }
                entries.append(slot.details.entry(date: date, type: slot.type))
            }
        }
        return entries
    }
}
#endif
