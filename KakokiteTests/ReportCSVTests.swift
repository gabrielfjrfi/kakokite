import Foundation
import Testing
@testable import Kakokite

@Suite(.simulatorOnly) struct ReportCSVTests {

    private func calendar(_ zone: String = "Europe/Madrid") throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: zone))
        return calendar
    }

    private func date(
        _ calendar: Calendar, _ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0
    ) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)))
    }

    /// The rows of a CSV text without the header; fails unless every line,
    /// the last included, ends with CRLF.
    private func rows(_ csv: String) throws -> [String] {
        #expect(csv.hasSuffix("\r\n"))
        let lines = csv.components(separatedBy: "\r\n")
        #expect(lines.last == "")
        return Array(lines.dropFirst().dropLast())
    }

    @Test func headerAndAFullRow() throws {
        let calendar = try calendar()
        let entry = ReportEntry(
            date: try date(calendar, 2026, 12, 5, 9, 5),
            type: .type1,
            urgency: .moderate,
            pain: .severe,
            blood: true,
            colour: .darkBrown,
            size: .large,
            durationMinutes: 12,
            note: "After a late dinner"
        )

        let csv = ReportCSV.entries([entry], calendar: calendar)

        #expect(csv == "date,time,type,urgency,pain,blood,colour,size,duration_minutes,note\r\n"
            + "2026-12-05,09:05,1,moderate,severe,yes,darkBrown,large,12,After a late dinner\r\n")
    }

    @Test func unsetValuesAreEmptyAndBloodNoIsNo() throws {
        let calendar = try calendar()
        let csv = ReportCSV.entries(
            [
                ReportEntry(date: try date(calendar, 2026, 12, 5, 21, 45), type: .type7),
                ReportEntry(date: try date(calendar, 2026, 12, 6, 0, 0), type: .type4, pain: Severity.none, blood: false),
            ],
            calendar: calendar
        )

        #expect(try rows(csv) == [
            "2026-12-05,21:45,7,,,,,,,",
            "2026-12-06,00:00,4,,none,no,,,,",
        ])
    }

    @Test func noEntriesIsTheHeaderAlone() throws {
        let csv = ReportCSV.entries([], calendar: try calendar())

        #expect(csv == ReportCSV.entriesHeader + "\r\n")
    }

    @Test func notesWithCommasQuotesAndLineBreaksAreQuoted() throws {
        let calendar = try calendar()
        let when = try date(calendar, 2026, 12, 5, 8)
        func row(_ note: String) throws -> String {
            let csv = ReportCSV.entries([ReportEntry(date: when, type: .type4, note: note)], calendar: calendar)
            // Not split into lines: a note may hold a line break.
            let prefix = ReportCSV.entriesHeader + "\r\n2026-12-05,08:00,4,,,,,,,"
            #expect(csv.hasPrefix(prefix))
            #expect(csv.hasSuffix("\r\n"))
            // CR LF is one character to Swift.
            return String(csv.dropFirst(prefix.count).dropLast(1))
        }

        #expect(try row("plain note") == "plain note")
        #expect(try row("coffee, then a walk") == "\"coffee, then a walk\"")
        #expect(try row("she said \"wait\"") == "\"she said \"\"wait\"\"\"")
        #expect(try row("first line\nsecond line") == "\"first line\nsecond line\"")
        #expect(try row("first line\r\nsecond line") == "\"first line\r\nsecond line\"")
        #expect(try row("carriage\rreturn") == "\"carriage\rreturn\"")
        #expect(try row("naïve café 💩") == "naïve café 💩")
    }

    @Test func aNoteThatLooksLikeAFormulaGetsAnApostrophe() throws {
        let calendar = try calendar()
        let when = try date(calendar, 2026, 12, 5, 8)
        let notes = ["=SUM(A1:A9)", "+1", "-2 kg", "@home", "=1,2", "a=b", "'quoted", " =spaced"]

        let csv = ReportCSV.entries(notes.map { ReportEntry(date: when, type: .type4, note: $0) }, calendar: calendar)

        #expect(try rows(csv).map { String($0.dropFirst("2026-12-05,08:00,4,,,,,,,".count)) } == [
            "'=SUM(A1:A9)",
            "'+1",
            "'-2 kg",
            "'@home",
            // Guarded, then quoted for its comma.
            "\"'=1,2\"",
            "a=b",
            "'quoted",
            " =spaced",
        ])
    }

    @Test func dateAndTimeAreFixedWhateverTheLocale() throws {
        // A calendar as a Saudi locale has it: Islamic, with Arabic digits
        // when formatted. The CSV stays Gregorian with Western digits.
        var islamic = Calendar(identifier: .islamicUmmAlQura)
        islamic.locale = Locale(identifier: "ar_SA")
        islamic.timeZone = try #require(TimeZone(identifier: "Asia/Riyadh"))
        let madrid = try calendar()
        // 23:30 on 5 December in Madrid is 01:30 on the 6th in Riyadh.
        let when = try date(madrid, 2026, 12, 5, 23, 30)
        let entry = ReportEntry(date: when, type: .type3, durationMinutes: 4)

        #expect(try rows(ReportCSV.entries([entry], calendar: islamic)) == ["2026-12-06,01:30,3,,,,,,4,"])
        #expect(try rows(ReportCSV.entries([entry], calendar: madrid)) == ["2026-12-05,23:30,3,,,,,,4,"])
        #expect(try rows(ReportCSV.entries([entry], calendar: calendar("America/Los_Angeles")))
            == ["2026-12-05,14:30,3,,,,,,4,"])
    }

    @Test func fiberRowsHaveOneDecimal() throws {
        let calendar = try calendar()
        let days = [
            ReportSummary.FiberDay(day: try date(calendar, 2026, 12, 1), grams: 24),
            ReportSummary.FiberDay(day: try date(calendar, 2026, 12, 3), grams: 18.25),
            ReportSummary.FiberDay(day: try date(calendar, 2026, 12, 4), grams: 0),
            ReportSummary.FiberDay(day: try date(calendar, 2026, 12, 5), grams: 1234.56),
        ]

        let csv = ReportCSV.fiber(days, calendar: calendar)

        #expect(csv == "date,fiber_grams\r\n"
            + "2026-12-01,24.0\r\n"
            + "2026-12-03,18.2\r\n"
            + "2026-12-04,0.0\r\n"
            + "2026-12-05,1234.6\r\n")
        #expect(ReportCSV.fiber([], calendar: calendar) == "date,fiber_grams\r\n")
    }

    @Test func fileNamesCarryThePeriod() throws {
        let calendar = try calendar()
        let summary = ReportSummary(
            entries: [], fiber: nil, fiberTarget: 30,
            firstDay: try date(calendar, 2026, 9, 13), lastDay: try date(calendar, 2026, 12, 13),
            calendar: calendar
        )

        #expect(ReportFiles.name(.pdf, for: summary, calendar: calendar) == "Kakokite report 2026-09-13 to 2026-12-13.pdf")
        #expect(ReportFiles.name(.entriesCSV, for: summary, calendar: calendar)
            == "Kakokite entries 2026-09-13 to 2026-12-13.csv")
        #expect(ReportFiles.name(.fiberCSV, for: summary, calendar: calendar)
            == "Kakokite fiber 2026-09-13 to 2026-12-13.csv")
    }
}
