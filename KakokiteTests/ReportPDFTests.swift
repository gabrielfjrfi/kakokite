import CoreGraphics
import Foundation
import Testing
@testable import Kakokite

@Suite(.simulatorOnly) @MainActor struct ReportPDFTests {

    private func summary(entries: [ReportEntry] = []) throws -> ReportSummary {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Madrid"))
        let first = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 1)))
        let last = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 10)))
        return ReportSummary(
            entries: entries, fiber: nil, fiberTarget: 30, firstDay: first, lastDay: last, calendar: calendar
        )
    }

    /// A document with as many flagged entries as asked for, so that its
    /// "Entries to note" table has that many rows.
    private func document(flaggedRows: Int) throws -> ReportDocument {
        let base = try summary()
        let entries = (0..<flaggedRows).map { index in
            ReportEntry(date: base.firstDay.addingTimeInterval(Double(index) * 60), type: .type1, blood: true)
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Madrid"))
        return ReportDocument(
            summary: try summary(entries: entries),
            created: base.lastDay,
            calendar: calendar,
            locale: Locale(identifier: "en_AU")
        )
    }

    private func pageCount(_ data: Data) throws -> Int {
        let provider = try #require(CGDataProvider(data: data as CFData))
        return try #require(CGPDFDocument(provider)).numberOfPages
    }

    @Test func aSmallDocumentIsOnePageOfPDF() throws {
        let data = ReportPDF.data(for: try document(flaggedRows: 3), pageSize: .a4)

        #expect(!data.isEmpty)
        #expect(data.prefix(4) == Data("%PDF".utf8))
        #expect(try pageCount(data) == 1)
    }

    @Test func a200RowTableRunsOverSeveralPages() throws {
        let document = try document(flaggedRows: 200)
        guard case .table(let table) = document.sections[2].body else {
            Issue.record("Entries to note is not a table")
            return
        }
        #expect(table.rows.count == 200)

        let a4 = ReportPDF.data(for: document, pageSize: .a4)
        let letter = ReportPDF.data(for: document, pageSize: .usLetter)

        #expect(a4.prefix(4) == Data("%PDF".utf8))
        #expect(try pageCount(a4) > 1)
        // US Letter is shorter: at least as many pages.
        #expect(try pageCount(letter) >= pageCount(a4))
    }

    @Test func pageSizes() throws {
        let document = try document(flaggedRows: 0)
        func mediaBox(_ size: ReportPDF.PageSize) throws -> CGRect {
            let data = ReportPDF.data(for: document, pageSize: size)
            let provider = try #require(CGDataProvider(data: data as CFData))
            let pdf = try #require(CGPDFDocument(provider))
            let page = try #require(pdf.page(at: 1))
            return page.getBoxRect(.mediaBox)
        }

        #expect(abs(try mediaBox(.a4).width - 595.2) < 0.5)
        #expect(abs(try mediaBox(.a4).height - 841.8) < 0.5)
        #expect(abs(try mediaBox(.usLetter).width - 612) < 0.5)
        #expect(abs(try mediaBox(.usLetter).height - 792) < 0.5)
        #expect(ReportPDF.PageSize(locale: Locale(identifier: "en_US")) == .usLetter)
        #expect(ReportPDF.PageSize(locale: Locale(identifier: "en_AU")) == .a4)
        #expect(ReportPDF.PageSize(locale: Locale(identifier: "es_ES")) == .a4)
    }

    @Test func titleMetadataIsSet() throws {
        let data = ReportPDF.data(for: try document(flaggedRows: 0), pageSize: .a4)
        let provider = try #require(CGDataProvider(data: data as CFData))
        let pdf = try #require(CGPDFDocument(provider))
        let info = try #require(pdf.info)

        var title: CGPDFStringRef?
        #expect(CGPDFDictionaryGetString(info, "Title", &title))
        let text = try #require(title.flatMap { CGPDFStringCopyTextString($0) }) as String
        #expect(text == "Bowel movement record")
    }

    @Test func anEmptyTableDoesNotCrash() throws {
        func document(_ table: ReportDocument.Table) -> ReportDocument {
            ReportDocument(
                title: "Title",
                periodLine: "Period",
                createdLine: "Created",
                sections: [
                    ReportDocument.Section(heading: "Empty", body: .table(table)),
                    ReportDocument.Section(heading: "No lines", body: .lines([])),
                ],
                footerNote: "Footer"
            )
        }
        let column = ReportDocument.Column(title: "Count", alignment: .trailing)

        let noRows = ReportPDF.data(for: document(ReportDocument.Table(columns: [column], rows: [])), pageSize: .a4)
        let nothing = ReportPDF.data(for: document(ReportDocument.Table(columns: [], rows: [])), pageSize: .a4)
        let noSections = ReportPDF.data(
            for: ReportDocument(title: "", periodLine: "", createdLine: "", sections: [], footerNote: ""),
            pageSize: .usLetter
        )

        for data in [noRows, nothing, noSections] {
            #expect(data.prefix(4) == Data("%PDF".utf8))
            #expect(try pageCount(data) == 1)
        }
    }
}
