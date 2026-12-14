import SwiftData
import SwiftUI

/// The History screen (S2): every entry by day, newest first, with each
/// day's count, and "No movement" for days without one.
struct HistoryView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Every day from today back to the first entry, newest first.
    @State private var days: [HistoryDay] = []
    /// The entries behind `days`, fetched once per load and looked up by
    /// row, so that no row fetches.
    @State private var entries: [UUID: Entry] = [:]
    /// The moment of the last load: what "Today" and "Yesterday" refer to.
    @State private var loadedAt = Date.now
    /// The entry the details sheet is open for.
    @State private var editTarget: EntrySheet.Target?
    @State private var showsNewEntry = false
    /// The entry the delete question is about, while it is asked.
    @State private var deleteCandidateID: UUID?
    @State private var showsSaveError = false

    private var service: LogService { LogService(context: modelContext) }

    var body: some View {
        Group {
            if days.isEmpty {
                ContentUnavailableView {
                    Text("No entries yet")
                } description: {
                    Text("Entries appear here once you log a movement.")
                }
                .background(Color(.appBackground))
            } else {
                dayList
            }
        }
        .navigationTitle("History")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showsNewEntry = true
                } label: {
                    Image(systemName: "plus")
                }
                .tint(.accentColor)
                .accessibilityLabel(Text("Add entry"))
            }
        }
        .sheet(item: $editTarget) { target in
            EntrySheet(target: target, onChange: reload)
        }
        .sheet(isPresented: $showsNewEntry) {
            EntrySheet(mode: .new, onChange: reload)
        }
        // An alert, not a confirmation dialog: on a list the dialog is a
        // popover that points at the top of the list, away from the entry.
        .alert(
            "Delete this entry?",
            isPresented: Binding {
                deleteCandidateID != nil
            } set: { isPresented in
                if !isPresented {
                    deleteCandidateID = nil
                }
            },
            presenting: deleteCandidateID.flatMap { entries[$0] }
        ) { entry in
            Button("Delete", role: .destructive) {
                delete(entry)
            }
            Button("Cancel", role: .cancel) {}
        }
        .alert("That couldn't be saved. Try again.", isPresented: $showsSaveError) {
            Button("OK") {}
        }
        .onAppear {
            // Every time the tab is shown: an entry may have been logged or
            // undone on Log.
            reload()
        }
        .onChange(of: scenePhase) { _, phase in
            // "Today" follows the calendar day.
            if phase == .active {
                reload()
            }
        }
    }

    // MARK: List

    private var dayList: some View {
        List {
            ForEach(days) { day in
                Section {
                    ForEach(day.entryIDs, id: \.self) { id in
                        if let entry = entries[id] {
                            row(for: entry)
                        }
                    }
                } header: {
                    header(for: day)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(Color(.appBackground))
    }

    private func row(for entry: Entry) -> some View {
        EntryRow(entry: entry) {
            editTarget = EntrySheet.Target(entry: entry)
        }
        // The row brings its own padding, the same as on Log.
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color(.appSurface))
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button("Delete", role: .destructive) {
                deleteCandidateID = entry.id
            }
        }
    }

    /// The day on the left, its count on the right; one under the other at
    /// accessibility text sizes. One element for VoiceOver.
    private func header(for day: HistoryDay) -> some View {
        let heading = HistoryDays.heading(for: day.day, now: loadedAt)
        let count = Self.countText(for: day)
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
        return layout {
            // The label colours by name: inside a header, `.primary` and
            // `.secondary` are shades of the header's own grey.
            Text(heading)
                .font(.headline)
                .foregroundStyle(Color(.label))
            if !dynamicTypeSize.isAccessibilitySize {
                Spacer(minLength: 8)
            }
            Text(count)
                .font(.subheadline)
                .foregroundStyle(Color(.secondaryLabel))
        }
        .textCase(nil)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(heading), \(count)"))
        .accessibilityAddTraits(.isHeader)
    }

    /// "2 movements", "1 movement" or "No movement".
    private static func countText(for day: HistoryDay) -> String {
        day.entryIDs.isEmpty
            ? String(localized: "No movement")
            : String(localized: "\(day.entryIDs.count) movements")
    }

    // MARK: Actions

    /// A failed load shows the empty state.
    private func reload() {
        let now = Date.now
        let all = (try? service.allEntries()) ?? []
        loadedAt = now
        entries = Dictionary(all.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        days = HistoryDays.days(of: all.map { (id: $0.id, date: $0.date) }, now: now)
    }

    private func delete(_ entry: Entry) {
        do {
            try service.undo(entry)
            reload()
        } catch {
            showsSaveError = true
        }
    }
}

#Preview {
    NavigationStack {
        HistoryView()
    }
    .modelContainer(try! AppStore.makeContainer(for: AppEnvironment(arguments: ["Kakokite", "-FixtureData"])))
}
