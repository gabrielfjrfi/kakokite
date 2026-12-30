import Foundation
import Testing
@testable import Kakokite

@Suite(.simulatorOnly) struct TrendsSummaryTests {

    private func madrid() throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Madrid"))
        return calendar
    }

    private func date(
        _ calendar: Calendar, _ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0
    ) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)))
    }

    /// Monday 14 December 2026, noon. Four weeks back from it start on
    /// 17 November.
    private func fixedNow(_ calendar: Calendar) throws -> Date {
        try date(calendar, 2026, 12, 14, 12)
    }

    // MARK: Ranges

    @Test func rangeLengthsAreWholeWeeks() {
        #expect(TrendsRange.fourWeeks.dayCount == 28)
        #expect(TrendsRange.threeMonths.dayCount == 91)
        #expect(TrendsRange.year.dayCount == 364)
        #expect(TrendsRange.fourWeeks.weekCount == 4)
        #expect(TrendsRange.threeMonths.weekCount == 13)
        #expect(TrendsRange.year.weekCount == 52)
    }

    @Test func storedRawValuesNeverChange() {
        #expect(TrendsRange.fourWeeks.rawValue == "fourWeeks")
        #expect(TrendsRange.threeMonths.rawValue == "threeMonths")
        #expect(TrendsRange.year.rawValue == "year")
        #expect(TrendsRange(storedValue: "threeMonths") == .threeMonths)
        #expect(TrendsRange(storedValue: nil) == .fourWeeks)
        #expect(TrendsRange(storedValue: "something else") == .fourWeeks)
    }

    @Test func rangeEndsTodayAndNewestWeekEndsToday() throws {
        let calendar = try madrid()
        let now = try fixedNow(calendar)

        for range in TrendsRange.allCases {
            let summary = TrendsSummary(entries: [], fiber: nil, range: range, now: now, calendar: calendar)

            #expect(summary.days.count == range.dayCount)
            #expect(summary.days.last?.day == calendar.startOfDay(for: now))
            #expect(summary.weeks.count == range.weekCount)
            // The newest week is the last seven days, today included.
            #expect(try summary.weeks.last?.firstDay == date(calendar, 2026, 12, 8))
        }

        let fourWeeks = TrendsSummary(entries: [], fiber: nil, range: .fourWeeks, now: now, calendar: calendar)
        #expect(try fourWeeks.days.first?.day == date(calendar, 2026, 11, 17))
        #expect(try fourWeeks.weeks.map(\.firstDay) == [
            date(calendar, 2026, 11, 17),
            date(calendar, 2026, 11, 24),
            date(calendar, 2026, 12, 1),
            date(calendar, 2026, 12, 8),
        ])

        let interval = TrendsRange.fourWeeks.interval(endingOn: now, calendar: calendar)
        #expect(try interval.start == date(calendar, 2026, 11, 17))
        #expect(try interval.end == date(calendar, 2026, 12, 15))
    }

    @Test func rangeAcrossClockChangeHasEveryDayOnce() throws {
        let calendar = try madrid()
        // The clocks go back on 25 October 2026 and forward on 29 March.
        let cases: [(now: Date, range: TrendsRange)] = [
            (try date(calendar, 2026, 11, 10, 9), .fourWeeks),
            (try date(calendar, 2026, 4, 15, 9), .threeMonths),
            (try date(calendar, 2026, 12, 14, 9), .year),
        ]
        for item in cases {
            let days = item.range.days(endingOn: item.now, calendar: calendar)

            #expect(days.count == item.range.dayCount)
            #expect(Set(days).count == item.range.dayCount)
            #expect(days.allSatisfy { calendar.startOfDay(for: $0) == $0 })
            for (earlier, later) in zip(days, days.dropFirst()) {
                #expect(calendar.dateComponents([.day], from: earlier, to: later).day == 1)
            }
        }
        // An entry on the 25-hour day lands on that day and nowhere else.
        let now = try date(calendar, 2026, 11, 10, 9)
        let entry = (date: try date(calendar, 2026, 10, 25, 23, 30), type: StoolType.type4)
        let summary = TrendsSummary(entries: [entry], fiber: nil, range: .fourWeeks, now: now, calendar: calendar)
        let withEntry = summary.days.filter { !$0.types.isEmpty }
        #expect(try withEntry.map(\.day) == [date(calendar, 2026, 10, 25)])
    }

    // MARK: Days

    @Test func typesOfADayAreInTimeOrder() throws {
        let calendar = try madrid()
        let now = try fixedNow(calendar)
        let entries: [(date: Date, type: StoolType)] = [
            (try date(calendar, 2026, 12, 10, 21, 0), .type6),
            (try date(calendar, 2026, 12, 10, 7, 30), .type2),
            (try date(calendar, 2026, 12, 10, 13, 15), .type4),
            (try date(calendar, 2026, 12, 11, 8, 0), .type1),
        ]

        let summary = TrendsSummary(entries: entries, fiber: nil, range: .fourWeeks, now: now, calendar: calendar)

        let tenth = try #require(summary.days.first { $0.day == (try? date(calendar, 2026, 12, 10)) })
        #expect(tenth.types == [.type2, .type4, .type6])
        let eleventh = try #require(summary.days.first { $0.day == (try? date(calendar, 2026, 12, 11)) })
        #expect(eleventh.types == [.type1])
        #expect(summary.days.filter { !$0.types.isEmpty }.count == 2)
    }

    @Test func movementsPerDayIsCountOverDaysInRange() throws {
        let calendar = try madrid()
        let now = try fixedNow(calendar)
        let entries = try (0..<7).map { (date: try date(calendar, 2026, 12, 1 + $0, 9), type: StoolType.type4) }

        let fourWeeks = TrendsSummary(entries: entries, fiber: nil, range: .fourWeeks, now: now, calendar: calendar)
        #expect(fourWeeks.movementCount == 7)
        #expect(fourWeeks.movementsPerDay == 7.0 / 28.0)

        let threeMonths = TrendsSummary(entries: entries, fiber: nil, range: .threeMonths, now: now, calendar: calendar)
        #expect(threeMonths.movementsPerDay == 7.0 / 91.0)

        let none = TrendsSummary(entries: [], fiber: nil, range: .fourWeeks, now: now, calendar: calendar)
        #expect(none.movementCount == 0)
        #expect(none.movementsPerDay == 0)
        #expect(none.mostCommonType == nil)
    }

    // MARK: Weeks

    @Test func weeklyAverages() throws {
        let calendar = try madrid()
        let now = try fixedNow(calendar)
        // Week of 17 Nov: nothing. Week of 24 Nov: types 1, 2 and 6.
        // Week of 8 Dec: seven of type 4 and one of type 7.
        var entries: [(date: Date, type: StoolType)] = [
            (try date(calendar, 2026, 11, 24, 8), .type1),
            (try date(calendar, 2026, 11, 26, 8), .type2),
            (try date(calendar, 2026, 11, 30, 23, 59), .type6),
            (try date(calendar, 2026, 12, 14, 7), .type7),
        ]
        for day in 8...14 {
            entries.append((try date(calendar, 2026, 12, day, 6), .type4))
        }
        // Fiber on two days of the week of 24 Nov, on none of 1 Dec, and on
        // every day of 8 Dec.
        var fiber: [Date: Double] = [
            try date(calendar, 2026, 11, 25): 20,
            try date(calendar, 2026, 11, 28): 31,
        ]
        for day in 8...14 {
            fiber[try date(calendar, 2026, 12, day)] = Double(20 + day)
        }

        let summary = TrendsSummary(entries: entries, fiber: fiber, range: .fourWeeks, now: now, calendar: calendar)
        let weeks = summary.weeks

        #expect(weeks.count == 4)
        // No movement: zero per day, no average type.
        #expect(weeks[0].movementsPerDay == 0)
        #expect(weeks[0].averageType == nil)
        #expect(weeks[0].averageFiber == nil)
        // Fiber on only some days: averaged over those days.
        #expect(weeks[1].movementsPerDay == 3.0 / 7.0)
        #expect(weeks[1].averageType == 3)
        #expect(weeks[1].averageFiber == 25.5)
        #expect(weeks[2].movementsPerDay == 0)
        #expect(weeks[2].averageType == nil)
        #expect(weeks[2].averageFiber == nil)
        #expect(weeks[3].movementsPerDay == 8.0 / 7.0)
        #expect(weeks[3].averageType == (7.0 * 4 + 7) / 8)
        #expect(weeks[3].averageFiber == 31)
        #expect(summary.hasFiber == true)
    }

    // MARK: Outside the range, and no fiber

    @Test func entriesAndFiberOutsideTheRangeAreIgnored() throws {
        let calendar = try madrid()
        let now = try fixedNow(calendar)
        let entries: [(date: Date, type: StoolType)] = [
            (try date(calendar, 2026, 11, 16, 23, 59), .type1),   // the day before the range
            (try date(calendar, 2026, 11, 17, 0, 0), .type2),     // its first moment
            (try date(calendar, 2026, 12, 14, 23, 59), .type3),   // today
            (try date(calendar, 2026, 12, 15, 0, 0), .type4),     // tomorrow
            (try date(calendar, 2025, 12, 14, 12), .type5),       // a year ago
        ]
        let fiber: [Date: Double] = [
            try date(calendar, 2026, 11, 16): 50,
            try date(calendar, 2026, 11, 17): 10,
            try date(calendar, 2026, 12, 14): 20,
            try date(calendar, 2026, 12, 15): 50,
        ]

        let summary = TrendsSummary(entries: entries, fiber: fiber, range: .fourWeeks, now: now, calendar: calendar)

        #expect(summary.movementCount == 2)
        #expect(summary.days.first?.types == [.type2])
        #expect(summary.days.last?.types == [.type3])
        #expect(summary.days.compactMap(\.fiberGrams) == [10, 20])
        #expect(summary.averageFiber == 15)
    }

    @Test func nilFiberGivesNoFiberAnywhere() throws {
        let calendar = try madrid()
        let now = try fixedNow(calendar)
        let entries = [(date: try date(calendar, 2026, 12, 10, 9), type: StoolType.type4)]

        let summary = TrendsSummary(entries: entries, fiber: nil, range: .fourWeeks, now: now, calendar: calendar)

        #expect(summary.hasFiber == false)
        #expect(summary.days.allSatisfy { $0.fiberGrams == nil })
        #expect(summary.weeks.allSatisfy { $0.averageFiber == nil })
        #expect(summary.averageFiber == nil)
        #expect(summary.fiberSentence(target: 30, locale: Locale(identifier: "en_AU")) == nil)
    }

    // MARK: Sentences

    @Test func summarySentencesForAKnownInput() throws {
        let calendar = try madrid()
        let now = try fixedNow(calendar)
        let locale = Locale(identifier: "en_AU")
        let days = TrendsRange.fourWeeks.days(endingOn: now, calendar: calendar)
        // Type 1 every day, and type 3 too on the first ten: 38 movements.
        var entries: [(date: Date, type: StoolType)] = []
        var fiber: [Date: Double] = [:]
        for (index, day) in days.enumerated() {
            entries.append((day.addingTimeInterval(8 * 3600), .type1))
            if index < 10 {
                entries.append((day.addingTimeInterval(18 * 3600), .type3))
            }
            // Five days at or over 30 g; the average is 26.07 g.
            fiber[day] = index < 5 ? (index == 0 ? 30 : 31.25) : 25
        }

        let summary = TrendsSummary(entries: entries, fiber: fiber, range: .fourWeeks, now: now, calendar: calendar)

        #expect(summary.movementCount == 38)
        #expect(summary.mostCommonType == .type1)
        #expect(summary.daysReaching(target: 30) == 5)
        #expect(summary.movementsSentence(locale: locale) == "38 movements in 4 weeks, 1.4 per day, most often type 1.")
        #expect(
            summary.fiberSentence(target: 30, locale: locale)
                == "Fiber averaged 26 g per day; target 30 g; 5 of 28 days reached it."
        )
    }

    @Test func sentencesWithoutMovementsOrFiberValues() throws {
        let calendar = try madrid()
        let now = try fixedNow(calendar)
        let locale = Locale(identifier: "en_AU")

        let summary = TrendsSummary(entries: [], fiber: [:], range: .threeMonths, now: now, calendar: calendar)

        #expect(summary.movementsSentence(locale: locale) == "No movements in 3 months.")
        #expect(summary.fiberSentence(target: 25, locale: locale) == "No fiber recorded in 3 months; target 25 g.")
    }

    @Test func mostCommonTypePrefersTheLowerNumberWhenLevel() throws {
        let calendar = try madrid()
        let now = try fixedNow(calendar)
        let entries: [(date: Date, type: StoolType)] = [
            (try date(calendar, 2026, 12, 10, 9), .type5),
            (try date(calendar, 2026, 12, 11, 9), .type2),
            (try date(calendar, 2026, 12, 12, 9), .type5),
            (try date(calendar, 2026, 12, 13, 9), .type2),
            (try date(calendar, 2026, 12, 14, 9), .type7),
        ]

        let summary = TrendsSummary(entries: entries, fiber: nil, range: .fourWeeks, now: now, calendar: calendar)

        #expect(summary.mostCommonType == .type2)
    }

    // MARK: Formats

    @Test func formats() throws {
        let calendar = try madrid()
        let locale = Locale(identifier: "en_AU")
        let day = try date(calendar, 2026, 11, 16)

        #expect(TrendsFormat.oneDecimal(1.357, locale: locale) == "1.4")
        #expect(TrendsFormat.oneDecimal(1, locale: locale) == "1.0")
        #expect(TrendsFormat.grams(26.4, locale: locale) == "26 g")
        #expect(TrendsFormat.grams(27, spoken: true, locale: locale) == "27 grams")
        #expect(TrendsFormat.dayAndMonth(day, calendar: calendar, locale: locale) == "16 Nov")
        #expect(TrendsFormat.dayAndMonth(day, spoken: true, calendar: calendar, locale: locale) == "16 November")
    }
}
