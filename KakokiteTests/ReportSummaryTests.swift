import Foundation
import Testing
@testable import Kakokite

@Suite(.simulatorOnly) struct ReportSummaryTests {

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

    /// 1 to 10 December 2026: ten days.
    private func tenDays(
        entries: [ReportEntry],
        fiber: [Date: Double]? = nil,
        target: Int = 30
    ) throws -> ReportSummary {
        let calendar = try madrid()
        return ReportSummary(
            entries: entries,
            fiber: fiber,
            fiberTarget: target,
            firstDay: try date(calendar, 2026, 12, 1),
            lastDay: try date(calendar, 2026, 12, 10),
            calendar: calendar
        )
    }

    // MARK: Counts

    @Test func countsMovementsDaysAndPerWeek() throws {
        let calendar = try madrid()
        let summary = try tenDays(entries: [
            ReportEntry(date: try date(calendar, 2026, 12, 1, 8), type: .type4),
            ReportEntry(date: try date(calendar, 2026, 12, 1, 20), type: .type3),
            ReportEntry(date: try date(calendar, 2026, 12, 4, 9), type: .type4),
            ReportEntry(date: try date(calendar, 2026, 12, 10, 23, 59), type: .type1),
        ])

        #expect(summary.dayCount == 10)
        #expect(try summary.firstDay == date(calendar, 2026, 12, 1))
        #expect(try summary.lastDay == date(calendar, 2026, 12, 10))
        #expect(summary.movementCount == 4)
        // 4 movements / 10 days × 7.
        #expect(abs(summary.movementsPerWeek - 2.8) < 0.0001)
        // The 2nd, 3rd, 5th, 6th, 7th, 8th and 9th.
        #expect(summary.daysWithoutMovement == 7)
        #expect(summary.longestRunWithoutMovement == 5)
    }

    @Test func periodWithAMovementEveryDayHasNoRun() throws {
        let calendar = try madrid()
        let entries = try (1...10).map { ReportEntry(date: try date(calendar, 2026, 12, $0, 8), type: .type4) }

        let summary = try tenDays(entries: entries)

        #expect(summary.daysWithoutMovement == 0)
        #expect(summary.longestRunWithoutMovement == 0)
        #expect(abs(summary.movementsPerWeek - 7) < 0.0001)
    }

    @Test func periodWithNoMovementIsOneRun() throws {
        let summary = try tenDays(entries: [])

        #expect(summary.movementCount == 0)
        #expect(summary.movementsPerWeek == 0)
        #expect(summary.daysWithoutMovement == 10)
        #expect(summary.longestRunWithoutMovement == 10)
        #expect(summary.types.map(\.count) == [0, 0, 0, 0, 0, 0, 0])
        #expect(summary.types.map(\.percent) == [0, 0, 0, 0, 0, 0, 0])
        #expect(summary.weeks.map(\.averageType) == [nil, nil])
        #expect(summary.flagged.isEmpty)
    }

    @Test func aPeriodOfOneDay() throws {
        let calendar = try madrid()
        let day = try date(calendar, 2026, 12, 5)
        let summary = ReportSummary(
            entries: [ReportEntry(date: try date(calendar, 2026, 12, 5, 7), type: .type2)],
            fiber: nil, fiberTarget: 30, firstDay: day, lastDay: day, calendar: calendar
        )

        #expect(summary.dayCount == 1)
        #expect(summary.movementCount == 1)
        #expect(abs(summary.movementsPerWeek - 7) < 0.0001)
        #expect(summary.weeks.count == 1)
        #expect(summary.weeks.first?.dayCount == 1)
    }

    // MARK: Types

    @Test func allSevenTypesAreListedWithCountAndShare() throws {
        let calendar = try madrid()
        let types: [StoolType] = [.type4, .type4, .type4, .type1, .type7, .type7, .type3, .type4]
        let entries = try types.enumerated().map {
            ReportEntry(date: try date(calendar, 2026, 12, 1 + $0.offset, 8), type: $0.element)
        }

        let summary = try tenDays(entries: entries)

        #expect(summary.types.map(\.type) == StoolType.allCases)
        #expect(summary.types.map(\.count) == [1, 0, 1, 4, 0, 0, 2])
        // 12.5% rounds to 13 (away from zero), 50% and 25% are exact.
        #expect(summary.types.map(\.percent) == [13, 0, 13, 50, 0, 0, 25])
    }

    @Test func sharesSumTo100WithinRounding() throws {
        let calendar = try madrid()
        // Three types with a third each: 33 + 33 + 33.
        let thirds = try [StoolType.type1, .type2, .type3].enumerated().map {
            ReportEntry(date: try date(calendar, 2026, 12, 1 + $0.offset, 8), type: $0.element)
        }
        // Seven types with a seventh each: 14 × 7 = 98.
        let sevenths = try StoolType.allCases.enumerated().map {
            ReportEntry(date: try date(calendar, 2026, 12, 1 + $0.offset, 8), type: $0.element)
        }

        for entries in [thirds, sevenths] {
            let sum = try tenDays(entries: entries).types.reduce(0) { $0 + $1.percent }
            // Each of the seven shares is at most half a percent off.
            #expect(abs(sum - 100) <= 3)
        }
    }

    // MARK: Weeks

    @Test func weeksAreSevenDayBlocksFromTheFirstDayWithAShortLastOne() throws {
        let calendar = try madrid()
        let summary = try tenDays(
            entries: [
                ReportEntry(date: try date(calendar, 2026, 12, 1, 8), type: .type2),
                ReportEntry(date: try date(calendar, 2026, 12, 7, 8), type: .type5),
                ReportEntry(date: try date(calendar, 2026, 12, 8, 8), type: .type6),
            ],
            fiber: [
                try date(calendar, 2026, 12, 2): 20,
                try date(calendar, 2026, 12, 3): 30,
            ]
        )

        #expect(summary.weeks.count == 2)
        #expect(try summary.weeks.map(\.firstDay) == [date(calendar, 2026, 12, 1), date(calendar, 2026, 12, 8)])
        #expect(summary.weeks.map(\.dayCount) == [7, 3])
        #expect(summary.weeks.map(\.movements) == [2, 1])
        #expect(summary.weeks.map(\.averageType) == [3.5, 6])
        // Over the days that have a value; none in the second block.
        #expect(summary.weeks.map(\.averageFiber) == [25, nil])
    }

    @Test func thirteenWeeksAndOneDay() throws {
        let calendar = try madrid()
        let summary = ReportSummary(
            entries: [], fiber: nil, fiberTarget: 30,
            firstDay: try date(calendar, 2026, 9, 14), lastDay: try date(calendar, 2026, 12, 14),
            calendar: calendar
        )

        #expect(summary.dayCount == 92)
        #expect(summary.weeks.count == 14)
        #expect(summary.weeks.dropLast().allSatisfy { $0.dayCount == 7 })
        #expect(summary.weeks.last?.dayCount == 1)
        #expect(try summary.weeks.last?.firstDay == date(calendar, 2026, 12, 14))
    }

    // MARK: Entries to note

    @Test func flaggedEntriesAreBloodSeverePainAndSevereUrgencyOldestFirst() throws {
        let calendar = try madrid()
        let summary = try tenDays(entries: [
            // Given newest first: the summary sorts.
            ReportEntry(date: try date(calendar, 2026, 12, 9, 7), type: .type7, urgency: .severe),
            ReportEntry(date: try date(calendar, 2026, 12, 6, 7), type: .type4, urgency: .moderate, pain: .moderate, blood: false),
            ReportEntry(date: try date(calendar, 2026, 12, 5, 21, 30), type: .type1, urgency: .severe, pain: .severe, blood: true),
            ReportEntry(date: try date(calendar, 2026, 12, 5, 9, 5), type: .type2, pain: .severe),
            ReportEntry(date: try date(calendar, 2026, 12, 2, 7), type: .type3, blood: true),
            ReportEntry(date: try date(calendar, 2026, 12, 1, 7), type: .type4),
        ])

        #expect(try summary.flagged == [
            ReportSummary.FlaggedEntry(date: date(calendar, 2026, 12, 2, 7), type: .type3, flags: [.blood]),
            ReportSummary.FlaggedEntry(date: date(calendar, 2026, 12, 5, 9, 5), type: .type2, flags: [.severePain]),
            ReportSummary.FlaggedEntry(
                date: date(calendar, 2026, 12, 5, 21, 30), type: .type1, flags: [.blood, .severePain, .severeUrgency]
            ),
            ReportSummary.FlaggedEntry(date: date(calendar, 2026, 12, 9, 7), type: .type7, flags: [.severeUrgency]),
        ])
        #expect(summary.bloodCount == 2)
        #expect(summary.severePainCount == 2)
        #expect(summary.severeUrgencyCount == 2)
        #expect(summary.entries.map(\.date) == summary.entries.map(\.date).sorted())
    }

    // MARK: Fiber

    @Test func fiberFigures() throws {
        let calendar = try madrid()
        let summary = try tenDays(
            entries: [],
            fiber: [
                try date(calendar, 2026, 12, 1): 20,
                // Any moment of the day will do as the key.
                try date(calendar, 2026, 12, 2, 15): 30,
                try date(calendar, 2026, 12, 4): 34,
                try date(calendar, 2026, 12, 10): 0,
            ],
            target: 30
        )

        let fiber = try #require(summary.fiber)
        #expect(fiber.averagePerDay == 21)
        #expect(fiber.daysWithValue == 4)
        #expect(fiber.target == 30)
        // 30 reaches a target of 30.
        #expect(fiber.daysReachingTarget == 2)
        #expect(fiber.days.map(\.grams) == [20, 30, 34, 0])
        #expect(try fiber.days.map(\.day) == [
            date(calendar, 2026, 12, 1), date(calendar, 2026, 12, 2),
            date(calendar, 2026, 12, 4), date(calendar, 2026, 12, 10),
        ])
    }

    @Test func fiberNotIncludedIsNilAndIncludedWithoutValuesIsEmpty() throws {
        #expect(try tenDays(entries: []).fiber == nil)

        let withoutValues = try tenDays(entries: [], fiber: [:])
        let empty = try #require(withoutValues.fiber)
        #expect(empty.averagePerDay == nil)
        #expect(empty.daysWithValue == 0)
        #expect(empty.daysReachingTarget == 0)
        #expect(empty.days.isEmpty)
    }

    // MARK: The period

    @Test func entriesAndFiberOutsideThePeriodAreIgnored() throws {
        let calendar = try madrid()
        let summary = try tenDays(
            entries: [
                ReportEntry(date: try date(calendar, 2026, 11, 30, 23, 59), type: .type1, blood: true),
                ReportEntry(date: try date(calendar, 2026, 12, 1, 0, 0), type: .type4),
                ReportEntry(date: try date(calendar, 2026, 12, 10, 23, 59), type: .type4),
                ReportEntry(date: try date(calendar, 2026, 12, 11, 0, 0), type: .type7, urgency: .severe),
            ],
            fiber: [
                try date(calendar, 2026, 11, 30): 80,
                try date(calendar, 2026, 12, 1): 10,
                try date(calendar, 2026, 12, 11): 80,
            ]
        )

        #expect(summary.movementCount == 2)
        #expect(summary.entries.map(\.type) == [.type4, .type4])
        #expect(summary.flagged.isEmpty)
        #expect(summary.types.map(\.count) == [0, 0, 0, 2, 0, 0, 0])
        #expect(summary.fiber?.daysWithValue == 1)
        #expect(summary.fiber?.averagePerDay == 10)
    }

    @Test func aPeriodAcrossADaylightSavingChangeCountsCalendarDays() throws {
        let calendar = try madrid()
        // The clocks go back on 25 October 2026 (a 25-hour day) and forward
        // on 29 March 2026 (a 23-hour day).
        let autumn = ReportSummary(
            entries: [
                ReportEntry(date: try date(calendar, 2026, 10, 25, 23, 30), type: .type4),
                ReportEntry(date: try date(calendar, 2026, 10, 26, 0, 30), type: .type5),
            ],
            fiber: [try date(calendar, 2026, 10, 26): 25],
            fiberTarget: 30,
            firstDay: try date(calendar, 2026, 10, 20), lastDay: try date(calendar, 2026, 11, 2),
            calendar: calendar
        )
        #expect(autumn.dayCount == 14)
        #expect(autumn.weeks.map(\.dayCount) == [7, 7])
        #expect(try autumn.weeks.map(\.firstDay) == [date(calendar, 2026, 10, 20), date(calendar, 2026, 10, 27)])
        // Both entries fall in the first block: the 25th and the 26th.
        #expect(autumn.weeks.map(\.movements) == [2, 0])
        #expect(autumn.daysWithoutMovement == 12)
        #expect(autumn.longestRunWithoutMovement == 7)
        #expect(autumn.weeks.map(\.averageFiber) == [25, nil])

        let spring = ReportSummary(
            entries: [ReportEntry(date: try date(calendar, 2026, 3, 29, 3, 30), type: .type4)],
            fiber: nil, fiberTarget: 30,
            firstDay: try date(calendar, 2026, 3, 23), lastDay: try date(calendar, 2026, 4, 5),
            calendar: calendar
        )
        #expect(spring.dayCount == 14)
        #expect(spring.weeks.map(\.movements) == [1, 0])
        #expect(try spring.lastDay == date(calendar, 2026, 4, 5))
    }
}
