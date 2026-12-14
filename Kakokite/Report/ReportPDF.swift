import UIKit

/// Draws a `ReportDocument` as a PDF. This is paper: black text on white
/// with grey table rules and fixed print sizes, not the app's palette or
/// Dynamic Type.
enum ReportPDF {

    nonisolated enum PageSize: Equatable, Sendable {
        case a4, usLetter

        /// US Letter where the measurement system is US, A4 everywhere else.
        init(locale: Locale) {
            self = locale.measurementSystem == .us ? .usLetter : .a4
        }

        /// In points, 72 to the inch.
        var size: CGSize {
            switch self {
            case .a4: CGSize(width: 595.2, height: 841.8)
            case .usLetter: CGSize(width: 612, height: 792)
            }
        }
    }

    /// The whole document as PDF data, with the footer and "Page 1 of 2" on
    /// every page.
    static func data(for document: ReportDocument, pageSize: PageSize) -> Data {
        let size = pageSize.size
        var layout = Layout(pageSize: size)
        layout.add(document)
        let pages = layout.pages

        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextTitle as String: document.title,
            kCGPDFContextCreator as String: "Kakokite",
        ]
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: size), format: format)
        return renderer.pdfData { context in
            for (index, page) in pages.enumerated() {
                context.beginPage()
                for item in page {
                    item.draw(in: context.cgContext)
                }
                let footerTop = size.height - Layout.margin - Layout.footerHeight
                let footerRect = CGRect(x: Layout.margin, y: footerTop, width: layout.width, height: Layout.footerHeight)
                Item.text(Style.body.string(document.footerNote, alignment: .left), footerRect)
                    .draw(in: context.cgContext)
                Item.text(
                    Style.body.string(document.pageLabel(page: index + 1, of: pages.count), alignment: .right),
                    footerRect
                )
                .draw(in: context.cgContext)
            }
        }
    }

    // MARK: Styles

    private enum Style {
        case title, heading, body, columnTitle

        var font: UIFont {
            switch self {
            case .title: .systemFont(ofSize: 20, weight: .bold)
            case .heading: .systemFont(ofSize: 13, weight: .bold)
            case .body: .systemFont(ofSize: 10)
            case .columnTitle: .systemFont(ofSize: 10, weight: .semibold)
            }
        }

        func string(_ text: String, alignment: NSTextAlignment) -> NSAttributedString {
            let paragraph = NSMutableParagraphStyle()
            paragraph.alignment = alignment
            paragraph.lineBreakMode = .byWordWrapping
            return NSAttributedString(
                string: text,
                attributes: [.font: font, .foregroundColor: UIColor.black, .paragraphStyle: paragraph]
            )
        }
    }

    // MARK: Layout

    /// Something at a fixed place on a page.
    private enum Item {
        case text(NSAttributedString, CGRect)
        /// A horizontal grey rule.
        case rule(y: CGFloat, from: CGFloat, to: CGFloat, strong: Bool)

        func draw(in context: CGContext) {
            switch self {
            case .text(let string, let rect):
                string.draw(with: rect, options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
            case .rule(let y, let from, let to, let strong):
                context.saveGState()
                context.setStrokeColor(UIColor(white: strong ? 0.45 : 0.75, alpha: 1).cgColor)
                context.setLineWidth(strong ? 0.75 : 0.5)
                context.move(to: CGPoint(x: from, y: y))
                context.addLine(to: CGPoint(x: to, y: y))
                context.strokePath()
                context.restoreGState()
            }
        }
    }

    /// Places the document's text on pages, top to bottom, and starts a new
    /// page when something doesn't fit. Nothing is drawn here, so the page
    /// count is known before the first footer is.
    private struct Layout {
        /// 2 cm.
        static let margin: CGFloat = 2 / 2.54 * 72
        static let footerHeight: CGFloat = 14
        private static let footerGap: CGFloat = 12
        private static let cellPadding = CGSize(width: 6, height: 4)

        let pageSize: CGSize
        private(set) var pages: [[Item]] = [[]]
        private var y: CGFloat

        var width: CGFloat { pageSize.width - 2 * Self.margin }
        private var bottom: CGFloat { pageSize.height - Self.margin - Self.footerHeight - Self.footerGap }

        init(pageSize: CGSize) {
            self.pageSize = pageSize
            self.y = Self.margin
        }

        mutating func add(_ document: ReportDocument) {
            addText(document.title, style: .title, spaceAfter: 6)
            addText(document.periodLine, style: .body, spaceAfter: 2)
            addText(document.createdLine, style: .body, spaceAfter: 0)

            for section in document.sections {
                y += 20
                switch section.body {
                case .lines(let lines):
                    // The heading stays with its first line.
                    let first = lines.first.map { height(of: $0, style: .body, width: width) } ?? 0
                    reserve(height(of: section.heading, style: .heading, width: width) + 6 + first)
                    addText(section.heading, style: .heading, spaceAfter: 6)
                    for line in lines {
                        addText(line, style: .body, spaceAfter: 3)
                    }
                case .table(let table):
                    add(table, heading: section.heading)
                }
            }
        }

        // MARK: Text

        private func height(of text: String, style: Style, width: CGFloat) -> CGFloat {
            let bounds = style.string(text, alignment: .left).boundingRect(
                with: CGSize(width: width, height: .greatestFiniteMagnitude),
                options: [.usesLineFragmentOrigin, .usesFontLeading],
                context: nil
            )
            return ceil(bounds.height)
        }

        private func naturalWidth(of text: String, style: Style) -> CGFloat {
            ceil(style.string(text, alignment: .left).size().width)
        }

        private mutating func addText(_ text: String, style: Style, spaceAfter: CGFloat) {
            let height = height(of: text, style: style, width: width)
            reserve(height)
            place(.text(style.string(text, alignment: .left), CGRect(x: Self.margin, y: y, width: width, height: height)))
            y += height + spaceAfter
        }

        private mutating func place(_ item: Item) {
            pages[pages.count - 1].append(item)
        }

        /// Starts a new page unless `height` still fits on this one. On a
        /// fresh page it always "fits": something taller than a page is
        /// drawn anyway instead of looping.
        private mutating func reserve(_ height: CGFloat) {
            if y + height > bottom, y > Self.margin {
                pages.append([])
                y = Self.margin
            }
        }

        // MARK: Tables

        private mutating func add(_ table: ReportDocument.Table, heading: String) {
            let widths = columnWidths(for: table)
            let titles = table.columns.map(\.title)
            let titleHeight = rowHeight(titles, widths: widths, style: .columnTitle)
            let firstRow = table.rows.first.map { rowHeight($0, widths: widths, style: .body) } ?? 0

            // The heading stays with the column titles and the first row.
            reserve(height(of: heading, style: .heading, width: width) + 6 + titleHeight + firstRow)
            addText(heading, style: .heading, spaceAfter: 6)
            addRow(titles, table: table, widths: widths, style: .columnTitle, height: titleHeight, strongRule: true)

            for row in table.rows {
                let height = rowHeight(row, widths: widths, style: .body)
                // A row is never split: it moves to the next page whole,
                // under the column titles again.
                if y + height > bottom, y > Self.margin {
                    pages.append([])
                    y = Self.margin
                    addRow(titles, table: table, widths: widths, style: .columnTitle, height: titleHeight, strongRule: true)
                }
                addRow(row, table: table, widths: widths, style: .body, height: height, strongRule: false)
            }
        }

        /// Each column as wide as its widest text, if the page allows. What
        /// is left over is shared out equally; what is missing is taken
        /// from the text columns, whose cells then wrap.
        private func columnWidths(for table: ReportDocument.Table) -> [CGFloat] {
            guard !table.columns.isEmpty else { return [] }
            var widths = table.columns.enumerated().map { index, column in
                let cells = table.rows.compactMap { $0.indices.contains(index) ? $0[index] : nil }
                let widest = cells.map { naturalWidth(of: $0, style: .body) }.max() ?? 0
                return max(widest, naturalWidth(of: column.title, style: .columnTitle)) + 2 * Self.cellPadding.width
            }
            let total = widths.reduce(0, +)
            if total <= width {
                let extra = (width - total) / CGFloat(widths.count)
                widths = widths.map { $0 + extra }
            } else {
                let flexible = table.columns.indices.filter { table.columns[$0].alignment == .leading }
                let shrinkable = flexible.isEmpty ? Array(table.columns.indices) : flexible
                let shrinkableTotal = shrinkable.reduce(0) { $0 + widths[$1] }
                let fixedTotal = total - shrinkableTotal
                let scale = max(0.2, (width - fixedTotal) / shrinkableTotal)
                for index in shrinkable {
                    widths[index] *= scale
                }
            }
            return widths
        }

        private func rowHeight(_ cells: [String], widths: [CGFloat], style: Style) -> CGFloat {
            let tallest = zip(cells, widths).map { cell, width in
                height(of: cell, style: style, width: max(1, width - 2 * Self.cellPadding.width))
            }.max() ?? height(of: " ", style: style, width: width)
            return tallest + 2 * Self.cellPadding.height
        }

        private mutating func addRow(
            _ cells: [String],
            table: ReportDocument.Table,
            widths: [CGFloat],
            style: Style,
            height: CGFloat,
            strongRule: Bool
        ) {
            var x = Self.margin
            for (index, cell) in cells.enumerated() where index < widths.count {
                let alignment: NSTextAlignment = table.columns[index].alignment == .trailing ? .right : .left
                let rect = CGRect(
                    x: x + Self.cellPadding.width,
                    y: y + Self.cellPadding.height,
                    width: max(1, widths[index] - 2 * Self.cellPadding.width),
                    height: height - 2 * Self.cellPadding.height
                )
                place(.text(style.string(cell, alignment: alignment), rect))
                x += widths[index]
            }
            y += height
            place(.rule(y: y, from: Self.margin, to: Self.margin + width, strong: strongRule))
        }
    }
}
