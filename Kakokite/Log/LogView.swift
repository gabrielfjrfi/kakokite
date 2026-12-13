import SwiftData
import SwiftUI

/// The Log screen (S1): seven type buttons, then today's entries.
struct LogView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.appEnvironment) private var appEnvironment
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Today's entries, newest first.
    @State private var todayEntries: [Entry] = []
    /// The entry just logged, while its confirmation is on screen.
    @State private var justLogged: Entry?
    /// Changes on every successful log, to play the feedback.
    @State private var logCount = 0
    @State private var showsSaveError = false
    @State private var hasAppeared = false

    /// How long the confirmation stays on screen.
    private static let confirmationDuration: Duration = .seconds(6)

    private var service: LogService { LogService(context: modelContext) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                typeButtons
                todaySection
            }
            .padding()
        }
        .navigationTitle("Log")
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
            guard !hasAppeared else { return }
            hasAppeared = true
            reloadToday()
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

    // MARK: Type buttons

    private var typeButtons: some View {
        VStack(spacing: 12) {
            ForEach(StoolType.allCases) { type in
                Button {
                    log(type)
                } label: {
                    HStack(spacing: 12) {
                        Image(systemName: type.symbolName)
                            .font(.title)
                            .accessibilityHidden(true)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(type.title)
                                .font(.headline)
                            Text(type.summary)
                                .font(.subheadline)
                        }
                        .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                .buttonStyle(.bordered)
                // A rounded rectangle keeps wrapped text inside the shape
                // at large text sizes; the default capsule doesn't.
                .buttonBorderShape(.roundedRectangle(radius: 16))
                .accessibilityLabel(Text("\(type.title), \(type.summary)"))
                .accessibilityHint(Text("Logs a movement now"))
            }
        }
    }

    // MARK: Today

    private var todaySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Today")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)

            if todayEntries.isEmpty {
                Text("Nothing logged today")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(todayEntries) { entry in
                    entryRow(entry)
                    if entry.id != todayEntries.last?.id {
                        Divider()
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func entryRow(_ entry: Entry) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
        return layout {
            Text(Self.time(of: entry))
                .font(.body.monospacedDigit())
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.stoolType.title)
                    .font(.headline)
                Text(entry.stoolType.summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    // MARK: Confirmation

    private func confirmationBar(for entry: Entry) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            Text(Self.confirmationText(for: entry))
                .frame(maxWidth: .infinity, alignment: .leading)
            Button("Undo") {
                undo(entry)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
        .padding(.horizontal)
        .padding(.bottom, 8)
    }

    // MARK: Actions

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

    /// The time in the short style, following the device's 12 or 24 hour setting.
    private static func time(of entry: Entry) -> String {
        entry.date.formatted(date: .omitted, time: .shortened)
    }

    private static func confirmationText(for entry: Entry) -> String {
        String(localized: "Logged type \(entry.stoolType.rawValue) at \(time(of: entry))")
    }
}

#Preview {
    NavigationStack {
        LogView()
    }
    .modelContainer(try! AppStore.makeContainer(for: AppEnvironment(arguments: ["Kakokite", "-FixtureData"])))
}
