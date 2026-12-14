import SwiftData
import SwiftUI

/// The Report screen (S5): pick a period, then share a PDF summary to hand
/// to a doctor, or the entries as CSV.
struct ReportView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.fiberSource) private var fiberSource
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @AppStorage(FiberTarget.storageKey) private var storedTarget = FiberTarget.defaultGrams

    /// The start of the period's first and last day.
    @State private var from: Date
    @State private var to: Date
    /// The start of the day the screen was opened on: the latest To.
    @State private var today: Date
    @State private var includeFiber = true
    /// What the last load found; nil until the first one finishes.
    @State private var loaded: Loaded?
    /// The files the share sheet is open for.
    @State private var shared: SharedFiles?
    /// Every file written and not yet removed.
    @State private var writtenFiles: [URL] = []
    @State private var showsError = false

    private static let cardRadius: CGFloat = 16
    private static let cardGap: CGFloat = 12
    /// The period until changed: today and the 91 days before it.
    private static let defaultDaysBack = 91

    /// One load's result.
    private struct Loaded {
        let period: Period
        let entries: [ReportEntry]
        /// Grams by start of day; nil when fiber can't be read for the
        /// period.
        let fiber: [Date: Double]?
        let calendar: Calendar
    }

    private struct Period: Hashable {
        let from: Date
        let to: Date
    }

    private struct SharedFiles: Identifiable {
        let id = UUID()
        let urls: [URL]
    }

    init(now: Date = .now, calendar: Calendar = .current) {
        let today = calendar.startOfDay(for: now)
        let from = calendar.date(byAdding: .day, value: -Self.defaultDaysBack, to: today)
            .map(calendar.startOfDay(for:)) ?? today
        _today = State(initialValue: today)
        _to = State(initialValue: today)
        _from = State(initialValue: from)
    }

    private var isStacked: Bool { dynamicTypeSize.isAccessibilitySize }
    private var target: Int { FiberTarget.clamped(storedTarget) }

    /// The load for the period on screen; nil while it is being fetched.
    private var current: Loaded? {
        loaded.flatMap { $0.period == Period(from: from, to: to) ? $0 : nil }
    }

    /// Whether fiber can be offered at all for the period.
    private var canIncludeFiber: Bool { current?.fiber != nil }

    /// Whether the Include fiber toggle is on screen. `includeFiber` keeps
    /// its value while it is not.
    private var showsFiberOption: Bool {
        ReportOptions.showsFiberOption(
            fiberReadable: canIncludeFiber,
            movementCount: current?.entries.count ?? 0
        )
    }

    private var summary: ReportSummary? {
        current.map { loaded in
            ReportSummary(
                entries: loaded.entries,
                fiber: includeFiber ? loaded.fiber : nil,
                fiberTarget: target,
                firstDay: loaded.period.from,
                lastDay: loaded.period.to,
                calendar: loaded.calendar
            )
        }
    }

    var body: some View {
        let summary = summary
        let canShare = (summary?.movementCount ?? 0) > 0
        return ScrollView {
            VStack(alignment: .leading, spacing: Self.cardGap) {
                Text("A summary you can hand to a doctor.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
                periodCard
                if showsFiberOption {
                    card {
                        Toggle("Include fiber", isOn: $includeFiber)
                            .tint(.accentColor)
                    }
                }
                if let summary {
                    summaryCard(summary)
                }
                Button {
                    sharePDF()
                } label: {
                    Text("Share PDF")
                }
                .buttonStyle(ShareButtonStyle(isProminent: true))
                .disabled(!canShare)
                .padding(.top, 4)
                Button {
                    shareCSV()
                } label: {
                    Text("Share CSV")
                }
                .buttonStyle(ShareButtonStyle(isProminent: false))
                .disabled(!canShare)
            }
            .padding()
        }
        .background(Color(.appBackground))
        .navigationTitle("Report")
        .navigationBarTitleDisplayMode(.large)
        .task(id: Period(from: from, to: to)) {
            await load()
        }
        .onChange(of: to) {
            // From is at most To.
            if from > to {
                from = to
            }
        }
        .sheet(item: $shared, onDismiss: removeFiles) { files in
            ActivitySheet(urls: files.urls) {
                shared = nil
                removeFiles()
            }
            .ignoresSafeArea()
            .presentationDetents([.medium, .large])
        }
        .alert("The report couldn't be created. Try again.", isPresented: $showsError) {
            Button("OK") {}
        }
    }

    // MARK: Period

    private var periodCard: some View {
        VStack(spacing: 0) {
            dateRow("From", selection: $from, range: Date.distantPast...to)
            Divider()
                .overlay(Color(.appSeparator))
                .padding(.leading, 16)
            dateRow("To", selection: $to, range: Date.distantPast...today)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.appSurface), in: RoundedRectangle(cornerRadius: Self.cardRadius))
    }

    /// The label and the date side by side; one under the other at
    /// accessibility text sizes, where they don't fit on a line.
    private func dateRow(
        _ title: LocalizedStringResource,
        selection: Binding<Date>,
        range: ClosedRange<Date>
    ) -> some View {
        Group {
            if isStacked {
                VStack(alignment: .leading, spacing: 6) {
                    Text(title)
                        .accessibilityHidden(true)
                    DatePicker(selection: selection, in: range, displayedComponents: .date) {
                        Text(title)
                    }
                    .labelsHidden()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                DatePicker(selection: selection, in: range, displayedComponents: .date) {
                    Text(title)
                }
            }
        }
        .tint(.accentColor)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .frame(minHeight: 52)
    }

    // MARK: What the report holds

    /// `S5-options`: the size of the period and what the PDF shows.
    /// `S5-empty`: that there is nothing to report.
    @ViewBuilder private func summaryCard(_ summary: ReportSummary) -> some View {
        card {
            if summary.movementCount == 0 {
                Text("No movements in this period.")
            } else {
                let days = String(localized: "\(summary.dayCount) days")
                let movements = String(localized: "\(summary.movementCount) movements")
                Text("\(days) · \(movements)")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text("The PDF shows")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                VStack(alignment: .leading, spacing: 6) {
                    bullet("The period and how many movements per week")
                    bullet("How often each type occurred")
                    bullet("Entries with blood, severe pain or severe urgency")
                    if summary.fiber != nil {
                        bullet("Daily fiber against your target")
                    }
                }
                .padding(.top, 2)
            }
        }
    }

    private func bullet(_ text: LocalizedStringResource) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(verbatim: "•")
                .accessibilityHidden(true)
            Text(text)
        }
    }

    private func card(@ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            content()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.appSurface), in: RoundedRectangle(cornerRadius: Self.cardRadius))
    }

    // MARK: Actions

    /// One fetch of the period's entries and one question to the fiber
    /// source. A failed fetch reads as no entries.
    private func load() async {
        let calendar = Calendar.current
        let period = Period(from: from, to: to)
        let end = calendar.date(byAdding: .day, value: 1, to: period.to).map(calendar.startOfDay(for:)) ?? period.to
        let interval = DateInterval(start: period.from, end: max(period.from, end))

        let entries = ((try? LogService(context: modelContext).entries(in: interval)) ?? []).map(ReportEntry.init)
        let availability = await fiberSource.availability(for: interval, calendar: calendar)
        guard !Task.isCancelled else { return }

        let fiber: [Date: Double]?
        if case .available(let grams) = availability {
            fiber = grams
        } else {
            fiber = nil
        }
        loaded = Loaded(period: period, entries: entries, fiber: fiber, calendar: calendar)
    }

    private func sharePDF() {
        guard let summary, let calendar = current?.calendar else { return }
        let document = ReportDocument(summary: summary, created: .now, calendar: calendar)
        let data = ReportPDF.data(for: document, pageSize: ReportPDF.PageSize(locale: .current))
        share([(ReportFiles.name(.pdf, for: summary, calendar: calendar), data)])
    }

    private func shareCSV() {
        guard let summary, let calendar = current?.calendar else { return }
        var files = [(
            ReportFiles.name(.entriesCSV, for: summary, calendar: calendar),
            Data(ReportCSV.entries(summary.entries, calendar: calendar).utf8)
        )]
        if let fiber = summary.fiber {
            files.append((
                ReportFiles.name(.fiberCSV, for: summary, calendar: calendar),
                Data(ReportCSV.fiber(fiber.days, calendar: calendar).utf8)
            ))
        }
        share(files)
    }

    /// Writes the files and opens the share sheet for them. If one can't be
    /// written, none is left behind.
    private func share(_ files: [(name: String, data: Data)]) {
        removeFiles()
        do {
            var urls: [URL] = []
            for file in files {
                let url = ReportFiles.url(named: file.name)
                writtenFiles.append(url)
                try ReportFiles.write(file.data, to: url)
                urls.append(url)
            }
            shared = SharedFiles(urls: urls)
        } catch {
            removeFiles()
            showsError = true
        }
    }

    /// Called when the share sheet closes, whatever the outcome.
    private func removeFiles() {
        ReportFiles.remove(writtenFiles)
        writtenFiles = []
    }
}

private extension ReportEntry {
    init(_ entry: Entry) {
        self.init(
            date: entry.date,
            type: entry.stoolType,
            urgency: entry.urgency,
            pain: entry.pain,
            blood: entry.blood,
            colour: entry.colour,
            size: entry.size,
            durationMinutes: entry.durationMinutes,
            note: entry.note
        )
    }
}

/// What the Report screen offers for a period.
nonisolated enum ReportOptions {
    /// Include fiber is offered when fiber can be read for the period and
    /// the period has movements: in `S5-empty` it would change nothing.
    static func showsFiberOption(fiberReadable: Bool, movementCount: Int) -> Bool {
        fiberReadable && movementCount > 0
    }
}

/// The report's temporary files: their names, writing and removing them.
/// Nothing is logged.
nonisolated enum ReportFiles {
    nonisolated enum Kind {
        case pdf, entriesCSV, fiberCSV
    }

    /// "Kakokite report 2026-09-13 to 2026-12-13.pdf" and so on. File names
    /// are fixed, like the CSV headers.
    static func name(_ kind: Kind, for summary: ReportSummary, calendar: Calendar) -> String {
        let period = ReportCSV.dayStamp(summary.firstDay, calendar: calendar)
            + " to " + ReportCSV.dayStamp(summary.lastDay, calendar: calendar)
        switch kind {
        case .pdf: return "Kakokite report \(period).pdf"
        case .entriesCSV: return "Kakokite entries \(period).csv"
        case .fiberCSV: return "Kakokite fiber \(period).csv"
        }
    }

    /// In the temporary directory.
    static func url(named name: String) -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent(name, isDirectory: false)
    }

    static func write(_ data: Data, to url: URL) throws {
        try data.write(to: url, options: [.atomic, .completeFileProtection])
    }

    static func remove(_ urls: [URL]) {
        for url in urls {
            try? FileManager.default.removeItem(at: url)
        }
    }
}

/// The two share buttons, in the palette's colours whether available or
/// not: the accent for the main one, the surface for the other.
private struct ShareButtonStyle: ButtonStyle {
    let isProminent: Bool

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .foregroundStyle(foreground)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(background, in: RoundedRectangle(cornerRadius: 16))
            .contentShape(RoundedRectangle(cornerRadius: 16))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }

    private var foreground: Color {
        guard isEnabled else { return Color(.secondaryLabel) }
        // On the accent: near-white on the brown in Light Mode, near-black
        // on the light brown in Dark Mode.
        return isProminent ? Color(.appBackground) : .accentColor
    }

    private var background: Color {
        if isProminent {
            isEnabled ? .accentColor : Color(.appTrack)
        } else {
            Color(.appSurface)
        }
    }
}

/// The system share sheet for the report's files.
private struct ActivitySheet: UIViewControllerRepresentable {
    let urls: [URL]
    /// Called when the share sheet is done: something was shared, or it was
    /// closed without.
    let onClose: () -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: urls, applicationActivities: nil)
        controller.completionWithItemsHandler = { activity, completed, _, _ in
            // Backing out of one activity returns to the share sheet, which
            // still needs the files.
            if completed || activity == nil {
                onClose()
            }
        }
        return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

#Preview {
    let environment = AppEnvironment(arguments: ["Kakokite", "-FixtureData"])
    return NavigationStack {
        ReportView()
    }
    .modelContainer(try! AppStore.makeContainer(for: environment))
    .environment(\.fiberSource, environment.makeFiberSource())
}
