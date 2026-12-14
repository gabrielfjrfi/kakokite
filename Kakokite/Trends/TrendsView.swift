import Charts
import SwiftData
import SwiftUI

/// The Trends screen (S4): every movement by day and type, fiber per day
/// against the target, and weekly averages of both.
struct TrendsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.fiberSource) private var fiberSource
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.appEnvironment) private var appEnvironment

    /// The chosen range, as stored (see `TrendsRange`).
    @AppStorage(TrendsRange.storageKey) private var storedRange: String?
    @AppStorage(FiberTarget.storageKey) private var storedTarget = FiberTarget.defaultGrams

    /// What the last load found; nil until the first one finishes.
    @State private var loaded: Loaded?
    @State private var loadTask: Task<Void, Never>?
    @State private var showsTargetSheet = false
    /// Whether the Report screen (S5) is pushed.
    @State private var showsReport = false
    /// `-StartOnReport` pushes the report once, not every time Trends
    /// comes back.
    @State private var hasStartedOnReport = false

    @ScaledMetric(relativeTo: .body) private var movementsChartHeight: CGFloat = 160
    @ScaledMetric(relativeTo: .body) private var fiberChartHeight: CGFloat = 120

    private static let cardRadius: CGFloat = 16
    private static let cardGap: CGFloat = 12
    /// The text inside the charts stops growing here; the charts themselves
    /// keep growing, and the table is their text at every size.
    private static let largestChartTextSize = DynamicTypeSize.accessibility2
    /// How much taller than at the default size a chart may get: enough for
    /// its largest text.
    private static let largestChartScale: CGFloat = 1.75

    /// One load's result.
    private struct Loaded {
        let summary: TrendsSummary
        let fiber: FiberCard
        /// False when nothing has ever been logged (`S4-empty`).
        let hasEntries: Bool
        /// From the start of the first day to the end of the last.
        let domain: ClosedRange<Date>
        let calendar: Calendar
    }

    /// What stands between the movements chart and the table.
    private enum FiberCard {
        case none, chart, connect, noData
    }

    private var service: LogService { LogService(context: modelContext) }
    private var range: TrendsRange { TrendsRange(storedValue: storedRange) }
    private var target: Int { FiberTarget.clamped(storedTarget) }
    private var isStacked: Bool { dynamicTypeSize.isAccessibilitySize }

    var body: some View {
        Group {
            if let loaded {
                if loaded.hasEntries {
                    content(loaded)
                } else {
                    ContentUnavailableView {
                        Text("No trends yet")
                    } description: {
                        Text("Trends appear here once you log a movement.")
                    }
                    .background(Color(.appBackground))
                }
            } else {
                Color(.appBackground)
                    .ignoresSafeArea()
            }
        }
        .navigationTitle("Trends")
        .toolbar {
            // Not in `S4-empty`: there is nothing to report yet.
            if loaded?.hasEntries == true {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showsReport = true
                    } label: {
                        Image(systemName: "doc.text")
                    }
                    .tint(.accentColor)
                    .accessibilityLabel(Text("Create report"))
                }
            }
        }
        .navigationDestination(isPresented: $showsReport) {
            ReportView()
        }
        .sheet(isPresented: $showsTargetSheet) {
            FiberTargetSheet()
        }
        .onAppear {
            if appEnvironment.startsOnReport, !hasStartedOnReport {
                hasStartedOnReport = true
                showsReport = true
            }
            // Every time the tab is shown: entries may have changed on Log
            // or History.
            reload()
        }
        .onChange(of: scenePhase) { _, phase in
            // The range ends today, and fiber may have arrived meanwhile.
            if phase == .active {
                reload()
            }
        }
        .onChange(of: storedRange) {
            reload()
        }
        .onChange(of: storedTarget) {
            reload()
        }
    }

    private func content(_ loaded: Loaded) -> some View {
        ScrollView {
            VStack(spacing: Self.cardGap) {
                rangePicker
                movementsCard(loaded)
                switch loaded.fiber {
                case .none:
                    EmptyView()
                case .chart:
                    fiberCard(loaded)
                case .connect:
                    connectCard
                case .noData:
                    noFiberCard
                }
                weeklyCard(loaded)
            }
            .padding()
        }
        .background(Color(.appBackground))
    }

    // MARK: Range

    /// The app's own segments, in the palette's colours. A second tap on
    /// the selected range changes nothing: there is always a range.
    private var rangePicker: some View {
        OptionalSegments(
            label: "Range",
            options: TrendsRange.allCases.map { ($0, $0.title) },
            selection: Binding {
                range
            } set: { newValue in
                if let newValue {
                    storedRange = newValue.rawValue
                }
            }
        )
    }

    // MARK: Movements

    private func movementsCard(_ loaded: Loaded) -> some View {
        let summary = loaded.summary
        let perDay = TrendsFormat.oneDecimal(summary.movementsPerDay)
        return card {
            cardHeader("Movements by type") {
                Text("\(perDay) per day")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Chart(MovementPoint.points(for: summary.days)) { point in
                PointMark(
                    x: .value("Day", point.day, unit: .day, calendar: loaded.calendar),
                    y: .value("Type", point.y)
                )
                .symbolSize(dotSize(for: summary.range))
                .foregroundStyle(Color.accentColor)
            }
            .chartXScale(domain: loaded.domain)
            .chartYScale(domain: 0.5...7.5)
            .chartYAxis {
                // All seven types, always.
                AxisMarks(position: .leading, values: StoolType.allCases.map { Double($0.rawValue) }) { value in
                    AxisGridLine()
                        .foregroundStyle(Color(.appSeparator))
                    AxisValueLabel {
                        if let type = value.as(Double.self) {
                            axisNumber(Int(type))
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks(values: axisDays(for: summary)) { value in
                    AxisValueLabel(anchor: .topLeading) {
                        if let day = value.as(Date.self) {
                            Text(TrendsFormat.dayAndMonth(day, calendar: loaded.calendar))
                                .foregroundStyle(Color(.secondaryLabel))
                        }
                    }
                }
            }
            .frame(height: min(movementsChartHeight, Self.largestChartScale * 160))
            .dynamicTypeSize(...Self.largestChartTextSize)
            .spokenAs(summary.movementsSentence())
        }
    }

    /// A number on a chart's leading axis, in a space two digits wide
    /// whatever the number: both charts then start at the same place, and
    /// their days line up.
    private func axisNumber(_ number: Int) -> some View {
        Text(verbatim: "00")
            .hidden()
            .overlay(alignment: .trailing) {
                Text(number, format: .number)
                    .foregroundStyle(Color(.secondaryLabel))
            }
            .monospacedDigit()
    }

    /// Smaller points the more days there are.
    private func dotSize(for range: TrendsRange) -> CGFloat {
        switch range {
        case .fourWeeks: 44
        case .threeMonths: 22
        case .year: 9
        }
    }

    /// The days named under the movements chart: week starts, few enough to
    /// stay apart, and none so near the trailing edge that it is cut off.
    private func axisDays(for summary: TrendsSummary) -> [Date] {
        let step: Int
        switch summary.range {
        case .fourWeeks: step = isStacked ? 2 : 1
        case .threeMonths: step = isStacked ? 6 : 4
        case .year: step = isStacked ? 26 : 13
        }
        let weeks = summary.weeks
        return stride(from: 0, to: weeks.count, by: step)
            .filter { $0 == 0 || weeks.count - $0 >= step }
            .map { weeks[$0].firstDay }
    }

    // MARK: Fiber

    private func fiberCard(_ loaded: Loaded) -> some View {
        let summary = loaded.summary
        // A year of daily bars is too thin to read: one bar per week then,
        // the week's average over the days that have a value.
        let isWeekly = summary.range == .year
        let bars = isWeekly
            ? FiberBar.weekly(summary.weeks, calendar: loaded.calendar)
            : FiberBar.daily(summary.days, calendar: loaded.calendar)
        let top = max(bars.map(\.grams).max() ?? 0, Double(target)) * 1.08
        return card {
            cardHeader(isWeekly ? "Fiber per day, weekly average" : "Fiber per day") {
                Button {
                    showsTargetSheet = true
                } label: {
                    Text("Target \(TrendsFormat.grams(Double(target)))")
                        .font(.subheadline.weight(.semibold))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.accentColor)
                .accessibilityHint(Text("Changes your fiber target"))
            }
            Chart {
                ForEach(bars) { bar in
                    // From nothing up to the value, as wide as the day or
                    // week less its gap.
                    RectangleMark(
                        xStart: .value("Day", bar.start),
                        xEnd: .value("Day", bar.end),
                        yStart: .value("Grams", 0.0),
                        yEnd: .value("Grams", bar.grams)
                    )
                    .foregroundStyle(Color(.fiber))
                }
                RuleMark(y: .value("Target", Double(target)))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    .foregroundStyle(Color(.label))
            }
            .chartXScale(domain: loaded.domain)
            .chartYScale(domain: 0...top)
            .chartYAxis {
                // Nothing and the target: the rule's value is on the axis.
                AxisMarks(position: .leading, values: [0, Double(target)]) { value in
                    AxisValueLabel {
                        if let grams = value.as(Double.self) {
                            axisNumber(Int(grams))
                        }
                    }
                }
            }
            .chartXAxis(.hidden)
            .frame(height: min(fiberChartHeight, Self.largestChartScale * 120))
            .dynamicTypeSize(...Self.largestChartTextSize)
            .spokenAs(summary.fiberSentence(target: target) ?? "")
        }
    }

    /// `S4-nohealth`.
    private var connectCard: some View {
        card {
            Image(systemName: "heart")
                .font(.title2)
                .foregroundStyle(Color(.fiber))
                .accessibilityHidden(true)
            Text("See fiber next to your movements")
                .font(.title3.bold())
                .accessibilityAddTraits(.isHeader)
            Text("If a food app writes dietary fiber to Apple Health, Kakokite can show grams per day here. It only reads fiber and never writes anything.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button {
                connect()
            } label: {
                // On the accent: near-white on the brown in Light Mode,
                // near-black on the light brown in Dark Mode.
                Text("Connect Apple Health")
                    .font(.headline)
                    .foregroundStyle(Color(.appBackground))
                    .frame(maxWidth: .infinity, minHeight: 32)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.roundedRectangle(radius: Self.cardRadius))
            .tint(.accentColor)
            .padding(.top, 4)
        }
    }

    /// `S4-nofiber`.
    private var noFiberCard: some View {
        card {
            Text("No fiber found")
                .font(.title3.bold())
                .accessibilityAddTraits(.isHeader)
            Text("Kakokite found no dietary fiber in Apple Health. Check that a food app writes fiber to Apple Health, and that Kakokite may read it in Settings > Health > Data Access & Devices.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: Weekly averages

    private func weeklyCard(_ loaded: Loaded) -> some View {
        let summary = loaded.summary
        // A year is long: its newest week comes first.
        let weeks = summary.range == .year ? Array(summary.weeks.reversed()) : summary.weeks
        let rows = weeks.map { WeekRow(week: $0, hasFiber: summary.hasFiber, calendar: loaded.calendar) }
        return card {
            Text("Weekly averages")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            if isStacked {
                weekBlocks(rows)
            } else {
                weekTable(rows, hasFiber: summary.hasFiber)
            }
        }
    }

    /// One row per week. VoiceOver reads a row as one sentence, from its
    /// first cell; the column headings and the other cells are hidden from
    /// it.
    private func weekTable(_ rows: [WeekRow], hasFiber: Bool) -> some View {
        Grid(alignment: .trailing, horizontalSpacing: 16, verticalSpacing: 8) {
            GridRow {
                Text("Week of")
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("Per day")
                Text("Avg type")
                if hasFiber {
                    Text("Fiber")
                }
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)
            ForEach(rows) { row in
                Divider()
                    .overlay(Color(.appSeparator))
                GridRow {
                    Text(row.day)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityLabel(Text(row.spoken))
                    Group {
                        Text(row.perDay)
                        Text(row.averageType)
                        if hasFiber {
                            Text(row.fiber)
                        }
                    }
                    .accessibilityHidden(true)
                }
                .monospacedDigit()
            }
        }
    }

    /// At accessibility text sizes: one small block per week.
    private func weekBlocks(_ rows: [WeekRow]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(rows) { row in
                Divider()
                    .overlay(Color(.appSeparator))
                VStack(alignment: .leading, spacing: 4) {
                    Text("Week of \(row.day)")
                        .font(.headline)
                    blockLine("Per day", value: row.perDay)
                    blockLine("Avg type", value: row.averageType)
                    if row.hasFiber {
                        blockLine("Fiber", value: row.fiber)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(row.spoken))
            }
        }
    }

    private func blockLine(_ title: LocalizedStringResource, value: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer(minLength: 8)
            Text(value)
                .monospacedDigit()
        }
    }

    // MARK: Cards

    private func card(@ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.appSurface), in: RoundedRectangle(cornerRadius: Self.cardRadius))
    }

    /// The card's heading on the left and something on the right; one under
    /// the other at accessibility text sizes.
    private func cardHeader(
        _ title: LocalizedStringResource,
        @ViewBuilder trailing: () -> some View
    ) -> some View {
        let layout = isStacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
        return layout {
            Text(title)
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            if !isStacked {
                Spacer(minLength: 8)
            }
            trailing()
        }
    }

    // MARK: Actions

    private func reload() {
        loadTask?.cancel()
        loadTask = Task {
            await load()
        }
    }

    private func connect() {
        loadTask?.cancel()
        loadTask = Task {
            await fiberSource.connect()
            await load()
        }
    }

    /// One fetch of the range's entries and one question to the fiber
    /// source. A failed fetch reads as no entries.
    private func load() async {
        let now = Date.now
        let calendar = Calendar.current
        let range = range
        let interval = range.interval(endingOn: now, calendar: calendar)

        let entries = ((try? service.entries(in: interval)) ?? []).map { (date: $0.date, type: $0.stoolType) }
        // Only when the range holds nothing: is there anything older?
        let hasEntries = !entries.isEmpty || ((try? service.hasEntries()) ?? false)

        let availability = await fiberSource.availability(for: interval, calendar: calendar)
        guard !Task.isCancelled else { return }

        let fiber: [Date: Double]?
        let fiberCard: FiberCard
        switch availability {
        case .unavailable:
            (fiber, fiberCard) = (nil, .none)
        case .notConnected:
            (fiber, fiberCard) = (nil, .connect)
        case .noData:
            (fiber, fiberCard) = (nil, .noData)
        case .available(let grams):
            (fiber, fiberCard) = (grams, .chart)
        }
        loaded = Loaded(
            summary: TrendsSummary(entries: entries, fiber: fiber, range: range, now: now, calendar: calendar),
            fiber: fiberCard,
            hasEntries: hasEntries,
            domain: interval.start...interval.end,
            calendar: calendar
        )
    }
}

private extension View {
    /// Makes a chart one element for VoiceOver that reads `sentence`. The
    /// chart's own marks are hidden from it: the weekly table has the
    /// numbers.
    func spokenAs(_ sentence: String) -> some View {
        ZStack {
            accessibilityHidden(true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(sentence))
        .accessibilityAddTraits(.isImage)
    }
}

/// One point of the movements chart.
private struct MovementPoint: Identifiable {
    let id: Int
    let day: Date
    /// The type, moved a little up or down when the day has the same type
    /// more than once, so that every movement can be seen.
    let y: Double

    private static let spread = 0.42

    static func points(for days: [TrendsSummary.Day]) -> [MovementPoint] {
        var points: [MovementPoint] = []
        for day in days {
            let counts = Dictionary(grouping: day.types, by: { $0 }).mapValues(\.count)
            var seen: [StoolType: Int] = [:]
            for type in day.types {
                let index = seen[type, default: 0]
                seen[type] = index + 1
                let offset = (Double(index) - Double((counts[type] ?? 1) - 1) / 2) * spread
                points.append(MovementPoint(id: points.count, day: day.day, y: Double(type.rawValue) + offset))
            }
        }
        return points
    }
}

/// One bar of the fiber chart: a day, or a week for the 1 year range.
private struct FiberBar: Identifiable {
    /// The start of the day, or of the week's first day.
    let id: Date
    /// Where the bar starts and ends: a little inside its day or week, so
    /// that bars stand apart.
    let start: Date
    let end: Date
    let grams: Double

    /// The gap between two bars, as a share of a day.
    private static let dayGap = 0.2
    private static let weekGap = 1.5

    /// One bar per day that has a value.
    static func daily(_ days: [TrendsSummary.Day], calendar: Calendar) -> [FiberBar] {
        days.compactMap { day in
            day.fiberGrams.flatMap { bar(from: day.day, days: 1, gap: dayGap, grams: $0, calendar: calendar) }
        }
    }

    /// One bar per week that has an average.
    static func weekly(_ weeks: [TrendsSummary.Week], calendar: Calendar) -> [FiberBar] {
        weeks.compactMap { week in
            week.averageFiber.flatMap { bar(from: week.firstDay, days: 7, gap: weekGap, grams: $0, calendar: calendar) }
        }
    }

    private static func bar(from first: Date, days: Int, gap: Double, grams: Double, calendar: Calendar) -> FiberBar? {
        // In calendar days: a day is 23 or 25 hours when the clocks change.
        guard let next = calendar.date(byAdding: .day, value: days, to: first) else { return nil }
        let inset = next.timeIntervalSince(first) / Double(days) * gap / 2
        return FiberBar(id: first, start: first.addingTimeInterval(inset), end: next.addingTimeInterval(-inset), grams: grams)
    }
}

/// One week of the table, as text.
private struct WeekRow: Identifiable {
    let id: Date
    /// "16 Nov".
    let day: String
    let perDay: String
    /// "–" when the week has no movement.
    let averageType: String
    /// "–" when no day of the week has a value.
    let fiber: String
    let hasFiber: Bool
    /// "Week of 16 November, 1.1 per day, average type 1.5, fiber 27 grams".
    let spoken: String

    init(week: TrendsSummary.Week, hasFiber: Bool, calendar: Calendar) {
        let missing = String(localized: "–")
        let perDay = TrendsFormat.oneDecimal(week.movementsPerDay)
        id = week.firstDay
        day = TrendsFormat.dayAndMonth(week.firstDay, calendar: calendar)
        self.perDay = perDay
        averageType = week.averageType.map { TrendsFormat.oneDecimal($0) } ?? missing
        fiber = week.averageFiber.map { TrendsFormat.grams($0) } ?? missing
        self.hasFiber = hasFiber

        let spokenDay = TrendsFormat.dayAndMonth(week.firstDay, spoken: true, calendar: calendar)
        var parts = [
            String(localized: "Week of \(spokenDay)"),
            String(localized: "\(perDay) per day"),
            week.averageType.map { String(localized: "average type \(TrendsFormat.oneDecimal($0))") }
                ?? String(localized: "no average type"),
        ]
        if hasFiber {
            parts.append(
                week.averageFiber.map { String(localized: "fiber \(TrendsFormat.grams($0, spoken: true))") }
                    ?? String(localized: "no fiber value")
            )
        }
        spoken = parts.formatted(.list(type: .and, width: .narrow))
    }
}

#Preview {
    let environment = AppEnvironment(arguments: ["Kakokite", "-FixtureData"])
    return NavigationStack {
        TrendsView()
    }
    .modelContainer(try! AppStore.makeContainer(for: environment))
    .environment(\.fiberSource, environment.makeFiberSource())
}
