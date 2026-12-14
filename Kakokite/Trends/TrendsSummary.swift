import Foundation

/// How far back Trends looks. The raw values are what is stored, and they
/// never change.
nonisolated enum TrendsRange: String, CaseIterable, Sendable, Identifiable {
    case fourWeeks, threeMonths, year

    static let storageKey = "trendsRange"

    var id: String { rawValue }

    /// Unknown or missing stored values read as 4 weeks.
    init(storedValue: String?) {
        self = storedValue.flatMap(TrendsRange.init(rawValue:)) ?? .fourWeeks
    }

    /// Always whole weeks.
    var dayCount: Int {
        switch self {
        case .fourWeeks: 28
        case .threeMonths: 91
        case .year: 364
        }
    }

    var weekCount: Int { dayCount / 7 }

    /// "4 weeks", "3 months" or "1 year".
    var title: LocalizedStringResource {
        switch self {
        case .fourWeeks: "4 weeks"
        case .threeMonths: "3 months"
        case .year: "1 year"
        }
    }

    /// The start of every day in the range, oldest first. The last one is
    /// the day of `now`.
    ///
    /// Counted in calendar days back from today, never in seconds: a day is
    /// 23 or 25 hours long when the clocks change, and may not start at
    /// midnight.
    func days(endingOn now: Date, calendar: Calendar = .current) -> [Date] {
        let today = calendar.startOfDay(for: now)
        return (0..<dayCount).reversed().compactMap { daysAgo in
            calendar.date(byAdding: .day, value: -daysAgo, to: today).map(calendar.startOfDay(for:))
        }
    }

    /// From the start of the first day up to, but not including, the start
    /// of the day after `now`.
    func interval(endingOn now: Date, calendar: Calendar = .current) -> DateInterval {
        let today = calendar.startOfDay(for: now)
        let start = days(endingOn: now, calendar: calendar).first ?? today
        let end = calendar.date(byAdding: .day, value: 1, to: today).map(calendar.startOfDay(for:)) ?? now
        return DateInterval(start: start, end: max(start, end))
    }
}

/// Movements and fiber over a range, per day and per week: what the Trends
/// screen shows, and what its charts say to VoiceOver.
nonisolated struct TrendsSummary: Equatable, Sendable {

    nonisolated struct Day: Equatable, Sendable, Identifiable {
        /// The start of the day.
        let day: Date
        /// The types logged that day, in time order.
        let types: [StoolType]
        /// Grams of fiber, or nil when the day has no value.
        let fiberGrams: Double?

        var id: Date { day }
    }

    nonisolated struct Week: Equatable, Sendable, Identifiable {
        /// The start of the week's first day.
        let firstDay: Date
        /// Movements divided by seven.
        let movementsPerDay: Double
        /// Nil when the week has no movement.
        let averageType: Double?
        /// Over the days that have a fiber value; nil when none has.
        let averageFiber: Double?

        var id: Date { firstDay }
    }

    let range: TrendsRange
    /// Every day of the range, oldest first.
    let days: [Day]
    /// Whole weeks, oldest first; the newest ends on the day of `now`.
    let weeks: [Week]
    /// False when fiber is not available: then no day or week has any.
    let hasFiber: Bool

    /// Entries and fiber outside the range are ignored. `fiber` is grams by
    /// day (any moment of the day will do as the key), or nil when fiber is
    /// not available.
    init(
        entries: [(date: Date, type: StoolType)],
        fiber: [Date: Double]?,
        range: TrendsRange,
        now: Date,
        calendar: Calendar = .current
    ) {
        let typesByDay = Dictionary(grouping: entries) { calendar.startOfDay(for: $0.date) }
            .mapValues { $0.sorted { $0.date < $1.date }.map(\.type) }
        let fiberByDay = fiber.map { fiber in
            Dictionary(fiber.map { (calendar.startOfDay(for: $0.key), $0.value) }, uniquingKeysWith: +)
        }

        let days = range.days(endingOn: now, calendar: calendar).map { day in
            Day(day: day, types: typesByDay[day] ?? [], fiberGrams: fiberByDay?[day])
        }
        self.range = range
        self.days = days
        self.hasFiber = fiber != nil
        self.weeks = stride(from: 0, to: days.count, by: 7).map { start in
            let week = days[start..<min(start + 7, days.count)]
            let types = week.flatMap(\.types)
            return Week(
                firstDay: week[start].day,
                movementsPerDay: Double(types.count) / Double(week.count),
                averageType: Self.average(types.map { Double($0.rawValue) }),
                averageFiber: Self.average(week.compactMap(\.fiberGrams))
            )
        }
    }

    /// The number of movements in the range.
    var movementCount: Int { days.reduce(0) { $0 + $1.types.count } }

    /// Movements divided by the days in the range.
    var movementsPerDay: Double {
        days.isEmpty ? 0 : Double(movementCount) / Double(days.count)
    }

    /// The type logged most often in the range; the lower number when two
    /// are level. Nil without movements.
    var mostCommonType: StoolType? {
        let counts = Dictionary(grouping: days.flatMap(\.types), by: { $0 }).mapValues(\.count)
        return counts.max { first, second in
            first.value != second.value ? first.value < second.value : first.key.rawValue > second.key.rawValue
        }?.key
    }

    /// Over the days that have a fiber value; nil when none has.
    var averageFiber: Double? { Self.average(days.compactMap(\.fiberGrams)) }

    /// How many days had at least `target` grams.
    func daysReaching(target: Int) -> Int {
        days.count { ($0.fiberGrams ?? 0) >= Double(target) && $0.fiberGrams != nil }
    }

    private static func average(_ values: [Double]) -> Double? {
        values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }

    // MARK: Sentences for VoiceOver

    /// The movements chart in one sentence: "38 movements in 4 weeks, 1.4
    /// per day, most often type 1."
    func movementsSentence(locale: Locale = .current) -> String {
        let rangeTitle = String(localized: range.title)
        guard let mostCommonType else {
            return String(localized: "No movements in \(rangeTitle).", locale: locale)
        }
        let count = String(localized: "\(movementCount) movements", locale: locale)
        let perDay = TrendsFormat.oneDecimal(movementsPerDay, locale: locale)
        return String(
            localized: "\(count) in \(rangeTitle), \(perDay) per day, most often type \(mostCommonType.rawValue).",
            locale: locale
        )
    }

    /// The fiber chart in one sentence: "Fiber averaged 26 g per day;
    /// target 30 g; 5 of 28 days reached it." Nil when fiber is not
    /// available.
    func fiberSentence(target: Int, locale: Locale = .current) -> String? {
        guard hasFiber else { return nil }
        let targetText = TrendsFormat.grams(Double(target), locale: locale)
        guard let averageFiber else {
            let rangeTitle = String(localized: range.title)
            return String(localized: "No fiber recorded in \(rangeTitle); target \(targetText).", locale: locale)
        }
        let average = TrendsFormat.grams(averageFiber, locale: locale)
        let reached = daysReaching(target: target)
        return String(
            localized: "Fiber averaged \(average) per day; target \(targetText); \(reached) of \(days.count) days reached it.",
            locale: locale
        )
    }
}

/// How Trends writes its numbers and dates.
nonisolated enum TrendsFormat {

    /// One decimal: "1.4".
    static func oneDecimal(_ value: Double, locale: Locale = .current) -> String {
        value.formatted(.number.precision(.fractionLength(1)).locale(locale))
    }

    /// Whole grams: "26 g", or "26 grams" spoken.
    static func grams(_ value: Double, spoken: Bool = false, locale: Locale = .current) -> String {
        Measurement(value: value, unit: UnitMass.grams).formatted(
            .measurement(
                width: spoken ? .wide : .abbreviated,
                usage: .asProvided,
                numberFormatStyle: .number.precision(.fractionLength(0))
            )
            .locale(locale)
        )
    }

    /// Day and month: "16 Nov", or "16 November" spoken.
    static func dayAndMonth(
        _ day: Date,
        spoken: Bool = false,
        calendar: Calendar = .current,
        locale: Locale = .current
    ) -> String {
        day.formatted(
            Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
                .day()
                .month(spoken ? .wide : .abbreviated)
        )
    }
}
