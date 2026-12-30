import Foundation
import Testing
@testable import Kakokite

@Suite(.simulatorOnly) struct ReportDocumentTests {

    private let locale = Locale(identifier: "en_AU")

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

    /// 1 to 10 December 2026, created on the 14th.
    private func document(entries: [ReportEntry], fiber: [Date: Double]?) throws -> ReportDocument {
        let calendar = try madrid()
        let summary = ReportSummary(
            entries: entries,
            fiber: fiber,
            fiberTarget: 30,
            firstDay: try date(calendar, 2026, 12, 1),
            lastDay: try date(calendar, 2026, 12, 10),
            calendar: calendar
        )
        return ReportDocument(summary: summary, created: try date(calendar, 2026, 12, 14, 9), calendar: calendar, locale: locale)
    }

    private func someEntries() throws -> [ReportEntry] {
        let calendar = try madrid()
        return [
            ReportEntry(date: try date(calendar, 2026, 12, 1, 7, 40), type: .type4),
            ReportEntry(date: try date(calendar, 2026, 12, 3, 9, 5), type: .type1, pain: .severe, blood: true),
            ReportEntry(date: try date(calendar, 2026, 12, 3, 19, 30), type: .type7, urgency: .severe),
            ReportEntry(date: try date(calendar, 2026, 12, 9, 8, 15), type: .type4, note: "After a late dinner"),
        ]
    }

    private func someFiber() throws -> [Date: Double] {
        let calendar = try madrid()
        return [
            try date(calendar, 2026, 12, 1): 20,
            try date(calendar, 2026, 12, 2): 31,
            try date(calendar, 2026, 12, 9): 26,
        ]
    }

    private func lines(_ section: ReportDocument.Section) throws -> [String] {
        guard case .lines(let lines) = section.body else {
            Issue.record("\(section.heading) is not lines")
            return []
        }
        return lines
    }

    private func table(_ section: ReportDocument.Section) throws -> ReportDocument.Table {
        guard case .table(let table) = section.body else {
            Issue.record("\(section.heading) is not a table")
            return ReportDocument.Table(columns: [], rows: [])
        }
        return table
    }

    /// Every string the document produces.
    private func allStrings(_ document: ReportDocument) -> [String] {
        var strings = [
            document.title, document.periodLine, document.createdLine, document.footerNote,
            document.pageLabel(page: 1, of: 2),
        ]
        for section in document.sections {
            strings.append(section.heading)
            switch section.body {
            case .lines(let lines):
                strings += lines
            case .table(let table):
                strings += table.columns.map(\.title)
                strings += table.rows.flatMap { $0 }
            }
        }
        return strings
    }

    // MARK: Header and footer

    @Test func headerAndFooter() throws {
        let document = try document(entries: try someEntries(), fiber: try someFiber())

        #expect(document.title == "Bowel movement record")
        #expect(document.periodLine == "1 December 2026 to 10 December 2026")
        #expect(document.createdLine == "Created 14 December 2026")
        #expect(document.footerNote == "Recorded with Kakokite. Not a medical assessment.")
        #expect(document.pageLabel(page: 1, of: 2) == "Page 1 of 2")
    }

    // MARK: Sections

    @Test func sectionOrderWithAndWithoutFiber() throws {
        let with = try document(entries: try someEntries(), fiber: try someFiber())
        let without = try document(entries: try someEntries(), fiber: nil)

        #expect(with.sections.map(\.heading) == ["Summary", "Types", "Entries to note", "Fiber", "By week"])
        #expect(without.sections.map(\.heading) == ["Summary", "Types", "Entries to note", "By week"])
    }

    @Test func summaryLines() throws {
        let document = try document(entries: try someEntries(), fiber: nil)

        #expect(try lines(document.sections[0]) == [
            "Period: 1 December 2026 to 10 December 2026, 10 days",
            "Movements: 4, 2.8 per week",
            "Days with no movement: 7",
            "Longest run of days with no movement: 5 days",
        ])
    }

    @Test func typesTableListsAllSevenWithTheAppsDescriptions() throws {
        let types = try table(try document(entries: try someEntries(), fiber: nil).sections[1])

        #expect(types.columns.map(\.title) == ["Type", "Description", "Count", "Share"])
        #expect(types.columns.map(\.alignment) == [.leading, .leading, .trailing, .trailing])
        #expect(types.rows.count == 7)
        #expect(types.rows[0] == ["Type 1", "Separate hard lumps", "1", "25%"])
        #expect(types.rows[1] == ["Type 2", "Lumpy and sausage-shaped", "0", "0%"])
        #expect(types.rows[3] == ["Type 4", "Smooth and soft", "2", "50%"])
        #expect(types.rows[6] == ["Type 7", "Watery, no solid pieces", "1", "25%"])
    }

    @Test func entriesToNoteTable() throws {
        let noted = try table(try document(entries: try someEntries(), fiber: nil).sections[2])

        #expect(noted.columns.map(\.title) == ["Date", "Time", "Type", "Noted"])
        #expect(noted.rows.count == 2)
        #expect(noted.rows[0][0] == "3 December 2026")
        #expect(noted.rows[0][2] == "Type 1")
        #expect(noted.rows[0][3] == "Blood, Severe pain")
        #expect(noted.rows[1][2] == "Type 7")
        #expect(noted.rows[1][3] == "Severe urgency")
        // The time as the locale writes it: the hour and the minutes are there.
        #expect(noted.rows[0][1].contains("9:05"))
        #expect(noted.rows[1][1].contains("7:30") || noted.rows[1][1].contains("19:30"))
    }

    @Test func noEntriesToNoteIsALine() throws {
        let calendar = try madrid()
        let document = try document(
            entries: [ReportEntry(date: try date(calendar, 2026, 12, 1, 7, 40), type: .type4, pain: .moderate, blood: false)],
            fiber: nil
        )

        #expect(try lines(document.sections[2]) == [
            "No entries with blood, severe pain or severe urgency in this period.",
        ])
    }

    @Test func fiberLines() throws {
        let document = try document(entries: try someEntries(), fiber: try someFiber())

        #expect(document.sections[3].heading == "Fiber")
        #expect(try lines(document.sections[3]) == [
            // (20 + 31 + 26) / 3 = 25.7.
            "Average per day: 26 g",
            "Target: 30 g per day",
            "Days that reached the target: 1",
            "Days with a value: 3",
        ])
    }

    @Test func fiberIncludedWithoutValuesIsALine() throws {
        let document = try document(entries: try someEntries(), fiber: [:])

        #expect(try lines(document.sections[3]) == ["No fiber recorded in this period."])
    }

    @Test func byWeekTableWithAndWithoutFiber() throws {
        let with = try table(try document(entries: try someEntries(), fiber: try someFiber()).sections[4])
        let without = try table(try document(entries: try someEntries(), fiber: nil).sections[3])

        #expect(with.columns.map(\.title) == ["Week of", "Movements", "Average type", "Fiber (g per day)"])
        #expect(with.columns.map(\.alignment) == [.leading, .trailing, .trailing, .trailing])
        #expect(with.rows == [
            // Types 4, 1 and 7; fiber 20 and 31.
            ["1 December 2026", "3", "4.0", "26"],
            // The short last block says how long it is.
            ["8 December 2026 (3 days)", "1", "4.0", "26"],
        ])
        #expect(without.columns.map(\.title) == ["Week of", "Movements", "Average type"])
        #expect(without.rows == [
            ["1 December 2026", "3", "4.0"],
            ["8 December 2026 (3 days)", "1", "4.0"],
        ])
    }

    @Test func missingWeekValuesAreADash() throws {
        let calendar = try madrid()
        let weeks = try table(try document(
            entries: [ReportEntry(date: try date(calendar, 2026, 12, 1, 7, 40), type: .type4)],
            fiber: [try date(calendar, 2026, 12, 1): 20]
        ).sections[4])

        #expect(weeks.rows[1] == ["8 December 2026 (3 days)", "0", "–", "–"])
    }

    @Test func everyRowHasAsManyCellsAsColumns() throws {
        let documents = [
            try document(entries: try someEntries(), fiber: try someFiber()),
            try document(entries: try someEntries(), fiber: nil),
            try document(entries: [], fiber: [:]),
        ]

        for document in documents {
            for section in document.sections {
                if case .table(let table) = section.body {
                    #expect(!table.columns.isEmpty)
                    #expect(table.rows.allSatisfy { $0.count == table.columns.count })
                }
            }
        }
    }

    // MARK: No interpretation

    @Test func noStringInterpretsTheData() throws {
        let forbidden = ["normal", "low", "good", "should"]
        let documents = [
            try document(entries: try someEntries(), fiber: try someFiber()),
            try document(entries: try someEntries(), fiber: nil),
            try document(entries: [], fiber: [:]),
        ]

        for document in documents {
            for string in allStrings(document) {
                let words = string.lowercased().split { !$0.isLetter }.map(String.init)
                for word in forbidden {
                    #expect(!words.contains(word), "\"\(string)\" says \"\(word)\"")
                }
            }
        }
    }
}
