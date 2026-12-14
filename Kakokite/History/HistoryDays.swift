import Foundation

/// One calendar day on the History screen.
nonisolated struct HistoryDay: Equatable, Sendable, Identifiable {
    /// The start of the day.
    let day: Date
    /// The day's entries, newest first; empty for a day with no entry.
    let entryIDs: [UUID]

    var id: Date { day }
}

/// Groups entries into days for the History screen, and names the days.
nonisolated enum HistoryDays {

    /// One element per calendar day from the day of `now` back to the day
    /// of the oldest entry, newest day first, including days with no
    /// entry. Empty when there are no entries.
    ///
    /// An entry dated after the day of `now` (the clock or the time zone
    /// was changed) is not dropped: the list then starts at its day.
    static func days(
        of entries: [(id: UUID, date: Date)],
        now: Date,
        calendar: Calendar = .current
    ) -> [HistoryDay] {
        guard let oldest = entries.map(\.date).min(), let newest = entries.map(\.date).max() else {
            return []
        }
        let first = calendar.startOfDay(for: oldest)
        let last = calendar.startOfDay(for: max(now, newest))
        guard let span = calendar.dateComponents([.day], from: first, to: last).day, span >= 0 else {
            return []
        }

        let byDay = Dictionary(grouping: entries) { calendar.startOfDay(for: $0.date) }

        var days: [HistoryDay] = []
        days.reserveCapacity(span + 1)
        for offset in 0...span {
            // Counted in calendar days from the last day, never in seconds:
            // a day is 23 or 25 hours long when the clocks change, and may
            // not start at midnight.
            guard let stepped = calendar.date(byAdding: .day, value: -offset, to: last) else { continue }
            let day = calendar.startOfDay(for: stepped)
            let ids = (byDay[day] ?? [])
                .sorted { $0.date > $1.date }
                .map(\.id)
            days.append(HistoryDay(day: day, entryIDs: ids))
        }
        return days
    }

    /// "Today", "Yesterday", otherwise weekday, day and month
    /// ("Friday 11 December"), with the year added when it isn't the
    /// year of `now`.
    static func heading(
        for day: Date,
        now: Date,
        calendar: Calendar = .current,
        locale: Locale = .current
    ) -> String {
        let today = calendar.startOfDay(for: now)
        if calendar.isDate(day, inSameDayAs: today) {
            return String(localized: "Today")
        }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
           calendar.isDate(day, inSameDayAs: yesterday) {
            return String(localized: "Yesterday")
        }
        var style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            .weekday(.wide)
            .day()
            .month(.wide)
        if calendar.component(.year, from: day) != calendar.component(.year, from: now) {
            style = style.year()
        }
        return day.formatted(style)
    }
}
