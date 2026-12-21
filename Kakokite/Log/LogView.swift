import SwiftData
import SwiftUI

/// The Log screen (S1): seven type buttons, then today's entries.
struct LogView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.appEnvironment) private var appEnvironment
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.showsSettings) private var showsSettings
    @Environment(SyncController.self) private var sync

    /// Today's entries, newest first.
    @State private var todayEntries: [Entry] = []
    /// The entry just logged, while its confirmation is on screen.
    @State private var justLogged: Entry?
    /// Changes on every successful log, to play the feedback.
    @State private var logCount = 0
    @State private var showsSaveError = false
    @State private var hasAppeared = false
    /// The entry the details sheet is open for.
    @State private var editTarget: EntrySheet.Target?

    /// How long the confirmation stays on screen.
    private static let confirmationDuration: Duration = .seconds(6)

    private static let cardGap: CGFloat = 8
    private static let cardRadius: CGFloat = 16

    @ScaledMetric private var buttonImageSize: CGFloat = 40

    private var service: LogService { LogService(context: modelContext) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if sync.choice == .iCloud && !sync.accountAvailable {
                    noAccountNotice
                }
                typeButtons
                todaySection
            }
            .padding()
        }
        .background(Color(.appBackground))
        .navigationTitle("Log")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showsSettings.wrappedValue = true
                } label: {
                    Image(systemName: "gearshape")
                }
                .tint(.accentColor)
                .accessibilityLabel(Text("Settings"))
            }
        }
        .sheet(item: $editTarget) { target in
            // A changed time can move an entry to another day, and a
            // deleted one disappears.
            EntrySheet(target: target, onChange: reloadToday)
        }
        .safeAreaInset(edge: .bottom) {
            if let justLogged {
                confirmationBar(for: justLogged)
            }
        }
        .sensoryFeedback(.success, trigger: logCount)
        .alert("That couldn't be saved. Try again.", isPresented: $showsSaveError) {
            Button("OK") {}
        }
        .task(id: justLogged?.id) {
            // Restarts whenever a different entry is confirmed, and is
            // cancelled when the bar goes away.
            guard let shown = justLogged, !appEnvironment.startsJustLogged else { return }
            try? await Task.sleep(for: Self.confirmationDuration)
            if !Task.isCancelled, justLogged?.id == shown.id {
                justLogged = nil
            }
        }
        .onAppear {
            // Every time the tab is shown: an entry may have been added,
            // changed or deleted on History.
            reloadToday()
            // The confirmation's entry may have been deleted there too.
            if let shown = justLogged, !todayEntries.contains(where: { $0 === shown }) {
                justLogged = nil
            }
            guard !hasAppeared else { return }
            hasAppeared = true
            if appEnvironment.startsJustLogged {
                log(.type4)
            }
        }
        .onChange(of: scenePhase) { _, phase in
            // "Today" follows the calendar day.
            if phase == .active {
                reloadToday()
            }
        }
    }

    // MARK: Sync notice

    /// Sync is on but this iPhone isn't signed in to iCloud (S1-noaccount).
    private var noAccountNotice: some View {
        // The symbol sits above the text at accessibility sizes, so the
        // text keeps the full width.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 10))
        return layout {
            Image(systemName: "icloud.slash")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text("iCloud sync is on, but this iPhone isn't signed in to iCloud. Sign in to iCloud in the Settings app to see your entries.")
                .font(.subheadline)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            Color(.appSurface),
            in: RoundedRectangle(cornerRadius: Self.cardRadius)
        )
        .accessibilityElement(children: .combine)
    }

    // MARK: Type buttons

    @ViewBuilder private var typeButtons: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: Self.cardGap) {
                ForEach(StoolType.allCases) { type in
                    typeButton(type)
                }
            }
        } else {
            // Two columns of cards that are all the same size; the odd one
            // out (type 7) sits alone in the left column of the last row.
            EqualCardGrid(columns: 2, spacing: Self.cardGap) {
                ForEach(StoolType.allCases) { type in
                    typeButton(type)
                }
            }
        }
    }

    private func typeButton(_ type: StoolType) -> some View {
        Button {
            log(type)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 10) {
                    typeImage(type, size: buttonImageSize)
                    Text(type.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                }
                Text(type.summary)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.leading)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .buttonStyle(CardButtonStyle())
        .accessibilityLabel(Text("\(type.title), \(type.summary)"))
        .accessibilityHint(Text("Logs a movement now"))
    }

    /// The type's character. Decorative: the title always sits next to it.
    private func typeImage(_ type: StoolType, size: CGFloat) -> some View {
        Image(type.imageName)
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }

    // MARK: Today

    private var todaySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            todayHeading

            if todayEntries.isEmpty {
                Text("Nothing logged today")
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(todayEntries) { entry in
                        EntryRow(entry: entry) {
                            openDetails(for: entry)
                        }
                        if entry.id != todayEntries.last?.id {
                            Divider()
                                .overlay(Color(.appSeparator))
                        }
                    }
                }
                .background(
                    Color(.appSurface),
                    in: RoundedRectangle(cornerRadius: Self.cardRadius)
                )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// "Today", with the number of movements beside it when there are any.
    private var todayHeading: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
        return layout {
            Text("Today")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            if !todayEntries.isEmpty {
                if !dynamicTypeSize.isAccessibilitySize {
                    Spacer(minLength: 8)
                }
                Text("\(todayEntries.count) movements")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Confirmation

    /// An inverted bar: the label colour behind, the background colour on
    /// top, so it stands out and keeps full contrast in Light and Dark Mode.
    private func confirmationBar(for entry: Entry) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            Text(Self.confirmationText(for: entry))
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity, alignment: .leading)
            Button {
                openDetails(for: entry)
            } label: {
                confirmationButtonLabel("Add details")
            }
            .buttonStyle(.plain)
            Button {
                undo(entry)
            } label: {
                confirmationButtonLabel("Undo")
            }
            .buttonStyle(.plain)
        }
        .foregroundStyle(Color(.systemBackground))
        .padding(.horizontal, 16)
        .padding(.vertical, dynamicTypeSize.isAccessibilitySize ? 12 : 4)
        .background(Color(.label), in: RoundedRectangle(cornerRadius: Self.cardRadius))
        .padding(.horizontal)
        .padding(.bottom, 8)
    }

    private func confirmationButtonLabel(_ title: LocalizedStringResource) -> some View {
        Text(title)
            .font(.subheadline.bold())
            .underline()
            .frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
    }

    // MARK: Actions

    /// Opens the details sheet. The confirmation for that entry goes away:
    /// its Undo would otherwise outlive a delete in the sheet.
    private func openDetails(for entry: Entry) {
        if justLogged?.id == entry.id {
            justLogged = nil
        }
        editTarget = EntrySheet.Target(entry: entry)
    }

    private func log(_ type: StoolType) {
        do {
            let entry = try service.log(type)
            reloadToday()
            logCount += 1
            justLogged = entry
            AccessibilityNotification.Announcement(Self.confirmationText(for: entry)).post()
        } catch {
            showsSaveError = true
        }
    }

    private func undo(_ entry: Entry) {
        do {
            try service.undo(entry)
            justLogged = nil
            reloadToday()
        } catch {
            showsSaveError = true
        }
    }

    private func reloadToday() {
        if let entries = try? service.entries(onDayOf: .now) {
            todayEntries = entries
        }
    }

    // MARK: Formatting

    private static func confirmationText(for entry: Entry) -> String {
        String(localized: "Logged type \(entry.stoolType.rawValue) at \(EntryRow.time(of: entry))")
    }
}

/// A card that dims while pressed.
private struct CardButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                Color(.appSurface),
                in: RoundedRectangle(cornerRadius: 16)
            )
            .contentShape(RoundedRectangle(cornerRadius: 16))
            .opacity(configuration.isPressed ? 0.5 : 1)
    }
}

/// A grid whose cells are all the same size: equal columns, and every cell
/// as tall as the tallest one in the whole grid. A last row that isn't full
/// starts at the leading edge and leaves the rest empty.
private struct EqualCardGrid: Layout {
    let columns: Int
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let width = proposal.width, !subviews.isEmpty else {
            return proposal.replacingUnspecifiedDimensions()
        }
        let cell = cellSize(in: width, subviews: subviews)
        let rows = CGFloat((subviews.count + columns - 1) / columns)
        return CGSize(width: width, height: rows * cell.height + (rows - 1) * spacing)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let cell = cellSize(in: bounds.width, subviews: subviews)
        for (index, subview) in subviews.enumerated() {
            let column = CGFloat(index % columns)
            let row = CGFloat(index / columns)
            subview.place(
                at: CGPoint(
                    x: bounds.minX + column * (cell.width + spacing),
                    y: bounds.minY + row * (cell.height + spacing)
                ),
                proposal: ProposedViewSize(cell)
            )
        }
    }

    private func cellSize(in width: CGFloat, subviews: Subviews) -> CGSize {
        let cellWidth = max(0, (width - spacing * CGFloat(columns - 1)) / CGFloat(columns))
        let height = subviews
            .map { $0.sizeThatFits(ProposedViewSize(width: cellWidth, height: nil)).height }
            .max() ?? 0
        return CGSize(width: cellWidth, height: height)
    }
}

#Preview {
    NavigationStack {
        LogView()
    }
    .modelContainer(try! AppStore.makeContainer(for: AppEnvironment(arguments: ["Kakokite", "-FixtureData"])))
    .environment(try! AppEnvironment(arguments: ["Kakokite", "-FixtureData"]).makeSyncController())
}
