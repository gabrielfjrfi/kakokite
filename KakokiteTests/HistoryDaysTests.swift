import Foundation
import Testing
@testable import Kakokite

@Suite(.simulatorOnly) struct HistoryDaysTests {

    private func calendar(_ zone: String = "Europe/Madrid") throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: zone))
        return calendar
    }

    private func date(
        _ calendar: Calendar, _ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12, _ minute: Int = 0
    ) throws -> Date {
        try #require(calendar.date(from: DateComponents(
            year: year, month: month, day: day, hour: hour, minute: minute
        )))
    }

    @Test func noEntriesGivesNoDays() throws {
        let calendar = try calendar()
        let now = try date(calendar, 2026, 6, 15)

        #expect(HistoryDays.days(of: [], now: now, calendar: calendar).isEmpty)
    }

    @Test func daysBetweenEntriesAreIncludedEmpty() throws {
        let calendar = try calendar()
        let now = try date(calendar, 2026, 6, 15, 18)
        let today = UUID()
        let threeDaysAgo = UUID()
        let entries = [
            (id: threeDaysAgo, date: try date(calendar, 2026, 6, 12, 9)),
            (id: today, date: try date(calendar, 2026, 6, 15, 8)),
        ]

        let days = HistoryDays.days(of: entries, now: now, calendar: calendar)

        #expect(days == [
            HistoryDay(day: try date(calendar, 2026, 6, 15, 0), entryIDs: [today]),
            HistoryDay(day: try date(calendar, 2026, 6, 14, 0), entryIDs: []),
            HistoryDay(day: try date(calendar, 2026, 6, 13, 0), entryIDs: []),
            HistoryDay(day: try date(calendar, 2026, 6, 12, 0), entryIDs: [threeDaysAgo]),
        ])
    }

    @Test func daysWithoutAnEntryTodayStillStartToday() throws {
        let calendar = try calendar()
        let now = try date(calendar, 2026, 6, 15, 7)
        let yesterday = UUID()

        let days = HistoryDays.days(
            of: [(id: yesterday, date: try date(calendar, 2026, 6, 14, 22))],
            now: now,
            calendar: calendar
        )

        #expect(days == [
            HistoryDay(day: try date(calendar, 2026, 6, 15, 0), entryIDs: []),
            HistoryDay(day: try date(calendar, 2026, 6, 14, 0), entryIDs: [yesterday]),
        ])
    }

    @Test func entriesWithinADayAreNewestFirst() throws {
        let calendar = try calendar()
        let now = try date(calendar, 2026, 6, 15, 23)
        let morning = UUID()
        let noon = UUID()
        let evening = UUID()
        let entries = [
            (id: noon, date: try date(calendar, 2026, 6, 15, 12)),
            (id: evening, date: try date(calendar, 2026, 6, 15, 21, 30)),
            (id: morning, date: try date(calendar, 2026, 6, 15, 6, 45)),
        ]

        let days = HistoryDays.days(of: entries, now: now, calendar: calendar)

        #expect(days.map(\.entryIDs) == [[evening, noon, morning]])
    }

    @Test func entriesEitherSideOfMidnightLandOnDifferentDays() throws {
        let calendar = try calendar()
        let now = try date(calendar, 2026, 6, 15, 12)
        let late = UUID()
        let early = UUID()
        let entries = [
            (id: late, date: try date(calendar, 2026, 6, 14, 23, 59)),
            (id: early, date: try date(calendar, 2026, 6, 15, 0, 1)),
        ]

        let days = HistoryDays.days(of: entries, now: now, calendar: calendar)

        #expect(days == [
            HistoryDay(day: try date(calendar, 2026, 6, 15, 0), entryIDs: [early]),
            HistoryDay(day: try date(calendar, 2026, 6, 14, 0), entryIDs: [late]),
        ])
    }

    /// Clocks in Madrid go back on 25 October 2026 (a 25-hour day) and
    /// forward on 29 March 2026 (a 23-hour day).
    @Test(arguments: [
        (start: [2026, 10, 20], end: [2026, 10, 30]),
        (start: [2026, 3, 24], end: [2026, 4, 3]),
    ])
    func everyDayAppearsOnceAcrossAClockChange(start: [Int], end: [Int]) throws {
        let calendar = try calendar()
        let now = try date(calendar, end[0], end[1], end[2], 12)
        let oldest = try date(calendar, start[0], start[1], start[2], 8)
        let onTheChange = try date(calendar, start[0], start[1], start[2] + 5, 2, 30)
        let oldestID = UUID()
        let changeID = UUID()

        let days = HistoryDays.days(
            of: [(id: oldestID, date: oldest), (id: changeID, date: onTheChange)],
            now: now,
            calendar: calendar
        )

        #expect(days.count == 11)
        var expected: [DateComponents] = []
        for offset in 0...10 {
            let day = try #require(calendar.date(byAdding: .day, value: -offset, to: now))
            expected.append(calendar.dateComponents([.year, .month, .day], from: day))
        }
        #expect(days.map { calendar.dateComponents([.year, .month, .day], from: $0.day) } == expected)
        #expect(days.allSatisfy { $0.day == calendar.startOfDay(for: $0.day) })
        #expect(Set(days.map(\.day)).count == 11)
        #expect(days[5].entryIDs == [changeID])
        #expect(days[10].entryIDs == [oldestID])
        #expect(days.map(\.entryIDs.count).reduce(0, +) == 2)
    }

    /// In Havana the clocks go forward at midnight (8 March 2026), so that
    /// day doesn't start at 00:00.
    @Test func everyDayAppearsOnceWhenADayHasNoMidnight() throws {
        let calendar = try calendar("America/Havana")
        let now = try date(calendar, 2026, 3, 12, 12)
        let oldestID = UUID()
        let changeID = UUID()
        let entries = [
            (id: oldestID, date: try date(calendar, 2026, 3, 5, 9)),
            (id: changeID, date: try date(calendar, 2026, 3, 8, 9)),
        ]

        let days = HistoryDays.days(of: entries, now: now, calendar: calendar)

        #expect(days.map { calendar.component(.day, from: $0.day) } == [12, 11, 10, 9, 8, 7, 6, 5])
        #expect(days[4].entryIDs == [changeID])
        #expect(days[7].entryIDs == [oldestID])
    }

    @Test func headingNamesTodayAndYesterday() throws {
        let calendar = try calendar()
        let locale = Locale(identifier: "en_AU")
        let now = try date(calendar, 2026, 12, 14, 9)

        #expect(HistoryDays.heading(
            for: try date(calendar, 2026, 12, 14, 0), now: now, calendar: calendar, locale: locale
        ) == "Today")
        #expect(HistoryDays.heading(
            for: try date(calendar, 2026, 12, 13, 0), now: now, calendar: calendar, locale: locale
        ) == "Yesterday")
    }

    @Test func headingIsDatedWithoutTheYearInTheSameYear() throws {
        let calendar = try calendar()
        let now = try date(calendar, 2026, 12, 14, 9)

        let heading = HistoryDays.heading(
            for: try date(calendar, 2026, 12, 11, 0),
            now: now,
            calendar: calendar,
            locale: Locale(identifier: "en_AU")
        )

        #expect(heading == "Friday 11 December")
    }

    @Test func headingHasTheYearInAnotherYear() throws {
        let calendar = try calendar()
        let now = try date(calendar, 2027, 1, 3, 9)

        let heading = HistoryDays.heading(
            for: try date(calendar, 2026, 12, 11, 0),
            now: now,
            calendar: calendar,
            locale: Locale(identifier: "en_AU")
        )

        #expect(heading == "Friday 11 December 2026")
    }
}
