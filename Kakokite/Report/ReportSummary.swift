import Foundation

/// One entry as the report sees it: plain values, no SwiftData.
nonisolated struct ReportEntry: Equatable, Sendable {
    let date: Date
    let type: StoolType
    var urgency: Severity?
    var pain: Severity?
    var blood: Bool?
    var colour: StoolColour?
    var size: StoolSize?
    var durationMinutes: Int?
    var note: String?
}

/// Everything the report says about a period, as numbers: what the PDF
/// prints and what the CSV files list. No wording and no interpretation.
nonisolated struct ReportSummary: Equatable, Sendable {

    /// How often one type occurred.
    nonisolated struct TypeCount: Equatable, Sendable {
        let type: StoolType
        let count: Int
        /// Share of all movements in whole percent; 0 without movements.
        let percent: Int
    }

    /// A block of up to seven days, counted from the period's first day.
    nonisolated struct Week: Equatable, Sendable {
        /// The start of the block's first day.
        let firstDay: Date
        /// Seven, or fewer for the last block.
        let dayCount: Int
        let movements: Int
        /// Nil when the block has no movement.
        let averageType: Double?
        /// Over the days that have a fiber value; nil when none has, or
        /// when fiber is not included.
        let averageFiber: Double?
    }

    /// What makes an entry one to note.
    nonisolated enum Flag: Equatable, Sendable {
        case blood, severePain, severeUrgency
    }

    /// An entry with blood, severe pain or severe urgency.
    nonisolated struct FlaggedEntry: Equatable, Sendable {
        let date: Date
        let type: StoolType
        /// Which apply, always in the order blood, pain, urgency.
        let flags: [Flag]
    }

    /// One day's fiber.
    nonisolated struct FiberDay: Equatable, Sendable {
        /// The start of the day.
        let day: Date
        let grams: Double
    }

    /// Fiber over the period, when it is included.
    nonisolated struct Fiber: Equatable, Sendable {
        /// Grams per day over the days that have a value; nil when none has.
        let averagePerDay: Double?
        let daysWithValue: Int
        /// The user's own target, in grams per day.
        let target: Int
        /// Days with at least `target` grams.
        let daysReachingTarget: Int
        /// The days that have a value, oldest first.
        let days: [FiberDay]
    }

    /// The start of the period's first and last day.
    let firstDay: Date
    let lastDay: Date
    /// Days in the period, both ends included.
    let dayCount: Int

    /// The entries in the period, oldest first.
    let entries: [ReportEntry]
    var movementCount: Int { entries.count }
    /// Movements divided by days, times seven.
    let movementsPerWeek: Double
    let daysWithoutMovement: Int
    /// The longest run of consecutive days with no movement.
    let longestRunWithoutMovement: Int

    /// All seven types, in order, zero included.
    let types: [TypeCount]
    /// Oldest first.
    let weeks: [Week]

    /// Oldest first.
    let flagged: [FlaggedEntry]
    let bloodCount: Int
    let severePainCount: Int
    let severeUrgencyCount: Int

    /// Nil when fiber is not included or not available.
    let fiber: Fiber?

    /// Entries and fiber outside the period are ignored. `fiber` is grams
    /// by day (any moment of the day will do as the key), or nil when fiber
    /// is not included or not available. The period runs from the day of
    /// `firstDay` to the day of `lastDay`, both included; a last day before
    /// the first gives a period of that one first day.
    init(
        entries: [ReportEntry],
        fiber: [Date: Double]?,
        fiberTarget: Int,
        firstDay: Date,
        lastDay: Date,
        calendar: Calendar = .current
    ) {
        let first = calendar.startOfDay(for: firstDay)
        let last = max(first, calendar.startOfDay(for: lastDay))

        // In calendar days, never in seconds: a day is 23 or 25 hours long
        // when the clocks change.
        var days: [Date] = []
        var offset = 0
        while let stepped = calendar.date(byAdding: .day, value: offset, to: first) {
            let day = calendar.startOfDay(for: stepped)
            guard day <= last else { break }
            days.append(day)
            offset += 1
        }
        let dayIndex = Dictionary(days.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })

        let inPeriod = entries
            .filter { dayIndex[calendar.startOfDay(for: $0.date)] != nil }
            .sorted { $0.date < $1.date }
        var typesByDay = [[StoolType]](repeating: [], count: days.count)
        for entry in inPeriod {
            if let index = dayIndex[calendar.startOfDay(for: entry.date)] {
                typesByDay[index].append(entry.type)
            }
        }

        let fiberByDay: [Date: Double]? = fiber.map { fiber in
            Dictionary(fiber.map { (calendar.startOfDay(for: $0.key), $0.value) }, uniquingKeysWith: +)
                .filter { dayIndex[$0.key] != nil }
        }

        self.firstDay = first
        self.lastDay = days.last ?? first
        self.dayCount = days.count
        self.entries = inPeriod
        self.movementsPerWeek = days.isEmpty ? 0 : Double(inPeriod.count) / Double(days.count) * 7
        self.daysWithoutMovement = typesByDay.count { $0.isEmpty }

        var longest = 0
        var run = 0
        for types in typesByDay {
            run = types.isEmpty ? run + 1 : 0
            longest = max(longest, run)
        }
        self.longestRunWithoutMovement = longest

        let total = inPeriod.count
        self.types = StoolType.allCases.map { type in
            let count = inPeriod.count { $0.type == type }
            let percent = total == 0 ? 0 : Int((Double(count) / Double(total) * 100).rounded())
            return TypeCount(type: type, count: count, percent: percent)
        }

        self.weeks = stride(from: 0, to: days.count, by: 7).map { start in
            let range = start..<min(start + 7, days.count)
            let types = typesByDay[range].flatMap { $0 }
            let grams = fiberByDay.map { fiberByDay in days[range].compactMap { fiberByDay[$0] } } ?? []
            return Week(
                firstDay: days[start],
                dayCount: range.count,
                movements: types.count,
                averageType: Self.average(types.map { Double($0.rawValue) }),
                averageFiber: Self.average(grams)
            )
        }

        self.flagged = inPeriod.compactMap { entry in
            var flags: [Flag] = []
            if entry.blood == true { flags.append(.blood) }
            if entry.pain == .severe { flags.append(.severePain) }
            if entry.urgency == .severe { flags.append(.severeUrgency) }
            return flags.isEmpty ? nil : FlaggedEntry(date: entry.date, type: entry.type, flags: flags)
        }
        self.bloodCount = inPeriod.count { $0.blood == true }
        self.severePainCount = inPeriod.count { $0.pain == .severe }
        self.severeUrgencyCount = inPeriod.count { $0.urgency == .severe }

        self.fiber = fiberByDay.map { fiberByDay in
            let fiberDays = days.compactMap { day in fiberByDay[day].map { FiberDay(day: day, grams: $0) } }
            return Fiber(
                averagePerDay: Self.average(fiberDays.map(\.grams)),
                daysWithValue: fiberDays.count,
                target: fiberTarget,
                daysReachingTarget: fiberDays.count { $0.grams >= Double(fiberTarget) },
                days: fiberDays
            )
        }
    }

    private static func average(_ values: [Double]) -> Double? {
        values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }
}
