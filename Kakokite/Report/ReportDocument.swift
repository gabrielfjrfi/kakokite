import Foundation

/// What the report's PDF says, as plain text: a header, sections of lines
/// or tables, and a footer. Built from a `ReportSummary`; `ReportPDF` only
/// draws it. Nothing here interprets the data.
nonisolated struct ReportDocument: Equatable, Sendable {

    nonisolated struct Column: Equatable, Sendable {
        nonisolated enum Alignment: Equatable, Sendable {
            case leading
            /// Numbers.
            case trailing
        }

        let title: String
        let alignment: Alignment
    }

    nonisolated struct Table: Equatable, Sendable {
        let columns: [Column]
        /// Every row has one cell per column.
        let rows: [[String]]
    }

    nonisolated enum Body: Equatable, Sendable {
        case lines([String])
        case table(Table)
    }

    nonisolated struct Section: Equatable, Sendable {
        let heading: String
        let body: Body
    }

    /// "Bowel movement record".
    let title: String
    /// "13 September 2026 to 13 December 2026".
    let periodLine: String
    /// "Created 14 December 2026".
    let createdLine: String
    let sections: [Section]
    /// "Recorded by the patient with Kakokite. Not a medical assessment."
    let footerNote: String

    private let locale: Locale

    /// A document with exactly these parts.
    init(
        title: String,
        periodLine: String,
        createdLine: String,
        sections: [Section],
        footerNote: String,
        locale: Locale = .current
    ) {
        self.title = title
        self.periodLine = periodLine
        self.createdLine = createdLine
        self.sections = sections
        self.footerNote = footerNote
        self.locale = locale
    }

    /// `created` is the day printed in the header. Dates are written the
    /// long way in `locale`, in the calendar's time zone.
    init(summary: ReportSummary, created: Date, calendar: Calendar = .current, locale: Locale = .current) {
        self.locale = locale
        let format = Format(calendar: calendar, locale: locale)

        title = String(localized: "Bowel movement record", locale: locale)
        let period = String(
            localized: "\(format.day(summary.firstDay)) to \(format.day(summary.lastDay))",
            locale: locale
        )
        periodLine = period
        createdLine = String(localized: "Created \(format.day(created))", locale: locale)
        footerNote = String(
            localized: "Recorded by the patient with Kakokite. Not a medical assessment.",
            locale: locale
        )

        var sections = [
            Self.summarySection(summary, period: period, format: format),
            Self.typesSection(summary, format: format),
            Self.notedSection(summary, format: format),
        ]
        if let fiber = summary.fiber {
            sections.append(Self.fiberSection(fiber, format: format))
        }
        sections.append(Self.weeksSection(summary, format: format))
        self.sections = sections
    }

    /// "Page 1 of 2".
    func pageLabel(page: Int, of count: Int) -> String {
        String(localized: "Page \(page) of \(count)", locale: locale)
    }

    // MARK: Sections

    private static func summarySection(_ summary: ReportSummary, period: String, format: Format) -> Section {
        let locale = format.locale
        let perWeek = format.oneDecimal(summary.movementsPerWeek)
        return Section(
            heading: String(localized: "Summary", locale: locale),
            body: .lines([
                String(localized: "Period: \(period), \(format.days(summary.dayCount))", locale: locale),
                String(localized: "Movements: \(summary.movementCount), \(perWeek) per week", locale: locale),
                String(localized: "Days with no movement: \(summary.daysWithoutMovement)", locale: locale),
                String(
                    localized: "Longest run of days with no movement: \(format.days(summary.longestRunWithoutMovement))",
                    locale: locale
                ),
            ])
        )
    }

    private static func typesSection(_ summary: ReportSummary, format: Format) -> Section {
        let locale = format.locale
        return Section(
            heading: String(localized: "Types", locale: locale),
            body: .table(Table(
                columns: [
                    Column(title: String(localized: "Type", locale: locale), alignment: .leading),
                    Column(title: String(localized: "Description", locale: locale), alignment: .leading),
                    Column(title: String(localized: "Count", locale: locale), alignment: .trailing),
                    Column(title: String(localized: "Share", locale: locale), alignment: .trailing),
                ],
                rows: summary.types.map { row in
                    [
                        String(localized: row.type.title),
                        String(localized: row.type.summary),
                        format.whole(row.count),
                        format.percent(row.percent),
                    ]
                }
            ))
        )
    }

    private static func notedSection(_ summary: ReportSummary, format: Format) -> Section {
        let locale = format.locale
        let heading = String(localized: "Entries to note", locale: locale)
        guard !summary.flagged.isEmpty else {
            return Section(
                heading: heading,
                body: .lines([
                    String(
                        localized: "No entries with blood, severe pain or severe urgency in this period.",
                        locale: locale
                    ),
                ])
            )
        }
        return Section(
            heading: heading,
            body: .table(Table(
                columns: [
                    Column(title: String(localized: "Date", locale: locale), alignment: .leading),
                    Column(title: String(localized: "Time", locale: locale), alignment: .leading),
                    Column(title: String(localized: "Type", locale: locale), alignment: .leading),
                    Column(title: String(localized: "Noted", locale: locale), alignment: .leading),
                ],
                rows: summary.flagged.map { entry in
                    let noted = entry.flags.map { flag in
                        switch flag {
                        case .blood: String(localized: "Blood", locale: locale)
                        case .severePain: String(localized: "Severe pain", locale: locale)
                        case .severeUrgency: String(localized: "Severe urgency", locale: locale)
                        }
                    }
                    return [
                        format.day(entry.date),
                        format.time(entry.date),
                        String(localized: entry.type.title),
                        noted.formatted(.list(type: .and, width: .narrow).locale(locale)),
                    ]
                }
            ))
        )
    }

    private static func fiberSection(_ fiber: ReportSummary.Fiber, format: Format) -> Section {
        let locale = format.locale
        let heading = String(localized: "Fiber", locale: locale)
        guard let average = fiber.averagePerDay else {
            return Section(
                heading: heading,
                body: .lines([String(localized: "No fiber recorded in this period.", locale: locale)])
            )
        }
        return Section(
            heading: heading,
            body: .lines([
                String(localized: "Average per day: \(format.grams(average))", locale: locale),
                String(localized: "Target: \(format.grams(Double(fiber.target))) per day", locale: locale),
                String(localized: "Days that reached the target: \(fiber.daysReachingTarget)", locale: locale),
                String(localized: "Days with a value: \(fiber.daysWithValue)", locale: locale),
            ])
        )
    }

    private static func weeksSection(_ summary: ReportSummary, format: Format) -> Section {
        let locale = format.locale
        let missing = String(localized: "–", locale: locale)
        var columns = [
            Column(title: String(localized: "Week of", locale: locale), alignment: .leading),
            Column(title: String(localized: "Movements", locale: locale), alignment: .trailing),
            Column(title: String(localized: "Average type", locale: locale), alignment: .trailing),
        ]
        if summary.fiber != nil {
            columns.append(Column(title: String(localized: "Fiber (g per day)", locale: locale), alignment: .trailing))
        }
        return Section(
            heading: String(localized: "By week", locale: locale),
            body: .table(Table(
                columns: columns,
                rows: summary.weeks.map { week in
                    let day = format.day(week.firstDay)
                    var row = [
                        // A last block shorter than a week says how long it is.
                        week.dayCount == 7 ? day : String(localized: "\(day) (\(format.days(week.dayCount)))", locale: locale),
                        format.whole(week.movements),
                        week.averageType.map(format.oneDecimal) ?? missing,
                    ]
                    if summary.fiber != nil {
                        row.append(week.averageFiber.map { format.whole(Int($0.rounded())) } ?? missing)
                    }
                    return row
                }
            ))
        )
    }

    // MARK: Numbers and dates

    private nonisolated struct Format {
        let calendar: Calendar
        let locale: Locale

        /// "13 September 2026".
        func day(_ date: Date) -> String {
            date.formatted(
                Date.FormatStyle(date: .long, time: .omitted, locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            )
        }

        /// "9:05" or "9:05 am", as the locale has it.
        func time(_ date: Date) -> String {
            date.formatted(
                Date.FormatStyle(date: .omitted, time: .shortened, locale: locale, calendar: calendar, timeZone: calendar.timeZone)
            )
        }

        func whole(_ value: Int) -> String {
            value.formatted(.number.locale(locale))
        }

        func oneDecimal(_ value: Double) -> String {
            TrendsFormat.oneDecimal(value, locale: locale)
        }

        /// "12%".
        func percent(_ value: Int) -> String {
            (Double(value) / 100).formatted(.percent.precision(.fractionLength(0)).locale(locale))
        }

        /// "26 g".
        func grams(_ value: Double) -> String {
            TrendsFormat.grams(value, locale: locale)
        }

        /// "1 day", "92 days".
        func days(_ count: Int) -> String {
            String(localized: "\(count) days", locale: locale)
        }
    }
}
