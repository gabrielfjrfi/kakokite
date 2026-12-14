import SwiftData
import SwiftUI

/// The entry sheet (S3-edit): correct an entry's time and type, fill in the
/// optional details, or delete the entry. Nothing is written until Save.
struct EntrySheet: View {

    /// The entry a sheet is open for, with its values as they were when the
    /// sheet opened. The values are copied once, so the sheet never reads an
    /// entry again after deleting it.
    struct Target: Identifiable {
        let id: UUID
        let entry: Entry
        let draft: EntryDraft

        init(entry: Entry) {
            self.id = entry.id
            self.entry = entry
            self.draft = EntryDraft(entry: entry)
        }
    }

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let entry: Entry
    private let original: EntryDraft
    /// Called after the entry was saved or deleted, before the sheet closes.
    private let onChange: () -> Void

    @State private var draft: EntryDraft
    @State private var showsDeleteConfirmation = false
    @State private var showsDiscardConfirmation = false
    @State private var showsSaveError = false

    @ScaledMetric private var typeImageSize: CGFloat = 30

    /// The durations on offer, in minutes.
    private static let durationChoices = [1, 2, 3, 5, 10, 15, 20, 30, 45, 60]

    init(target: Target, onChange: @escaping () -> Void) {
        self.entry = target.entry
        self.original = target.draft
        self.onChange = onChange
        self._draft = State(initialValue: target.draft)
    }

    private var hasChanges: Bool { draft != original }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Time", selection: $draft.date, in: ...Date.now)
                }
                typeSection
                Section {
                    OptionalSegments(
                        label: "Urgency",
                        options: Severity.allCases.map { ($0, $0.title) },
                        selection: $draft.urgency
                    )
                } header: {
                    Text("Urgency")
                }
                Section {
                    OptionalSegments(
                        label: "Pain",
                        options: Severity.allCases.map { ($0, $0.title) },
                        selection: $draft.pain
                    )
                } header: {
                    Text("Pain")
                }
                Section {
                    OptionalSegments(
                        label: "Blood",
                        options: [(false, "No"), (true, "Yes")],
                        selection: $draft.blood
                    )
                } header: {
                    Text("Blood")
                }
                Section {
                    Picker("Colour", selection: $draft.colour) {
                        Text("Not set").tag(StoolColour?.none)
                        ForEach(StoolColour.allCases) { colour in
                            Text(colour.title).tag(StoolColour?.some(colour))
                        }
                    }
                    Picker("Size", selection: $draft.size) {
                        Text("Not set").tag(StoolSize?.none)
                        ForEach(StoolSize.allCases) { size in
                            Text(size.title).tag(StoolSize?.some(size))
                        }
                    }
                    Picker("How long it took", selection: $draft.durationMinutes) {
                        Text("Not set").tag(Int?.none)
                        ForEach(durationOptions, id: \.self) { minutes in
                            Text("\(minutes) min").tag(Int?.some(minutes))
                        }
                    }
                    TextField("Note", text: $draft.note, axis: .vertical)
                        .lineLimit(1...8)
                        .onChange(of: draft.note) { _, note in
                            if note.count > EntryDraft.noteLimit {
                                draft.note = String(note.prefix(EntryDraft.noteLimit))
                            }
                        }
                }
                Section {
                    Button("Delete entry", role: .destructive) {
                        showsDeleteConfirmation = true
                    }
                    .frame(maxWidth: .infinity)
                    .confirmationDialog(
                        "Delete this entry?",
                        isPresented: $showsDeleteConfirmation,
                        titleVisibility: .visible
                    ) {
                        Button("Delete", role: .destructive) {
                            delete()
                        }
                        Button("Cancel", role: .cancel) {}
                    }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Entry details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        if hasChanges {
                            showsDiscardConfirmation = true
                        } else {
                            dismiss()
                        }
                    }
                    .confirmationDialog(
                        "Discard changes?",
                        isPresented: $showsDiscardConfirmation,
                        titleVisibility: .visible
                    ) {
                        Button("Discard", role: .destructive) {
                            dismiss()
                        }
                        Button("Keep editing", role: .cancel) {}
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save()
                    }
                }
            }
            .alert("That couldn't be saved. Try again.", isPresented: $showsSaveError) {
                Button("OK") {}
            }
        }
        .interactiveDismissDisabled(hasChanges)
    }

    // MARK: Type

    @ViewBuilder private var typeSection: some View {
        if dynamicTypeSize.isAccessibilitySize {
            Section {
                // The row shows the short title, which fits; the menu and
                // the line underneath give the description.
                Picker(selection: $draft.stoolType) {
                    ForEach(StoolType.allCases) { type in
                        Text("\(type.title), \(type.summary)").tag(type)
                    }
                } label: {
                    Text("Type")
                } currentValueLabel: {
                    Text(draft.stoolType.title)
                }
            } footer: {
                Text(draft.stoolType.summary)
            }
        } else {
            Section {
                HStack(spacing: 2) {
                    ForEach(StoolType.allCases) { type in
                        typeButton(type)
                    }
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
            } header: {
                Text("Type")
            } footer: {
                // The buttons say the same to VoiceOver.
                Text("\(draft.stoolType.title) · \(draft.stoolType.summary)")
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    .accessibilityHidden(true)
            }
        }
    }

    /// One of the seven equal buttons. The selected one has an outline, a
    /// tinted background and a bold number, so it isn't told by colour alone.
    private func typeButton(_ type: StoolType) -> some View {
        let isSelected = draft.stoolType == type
        let shape = RoundedRectangle(cornerRadius: 12)
        return Button {
            draft.stoolType = type
        } label: {
            VStack(spacing: 2) {
                Image(type.imageName)
                    .resizable()
                    .scaledToFit()
                    .frame(width: typeImageSize, height: typeImageSize)
                Text(type.rawValue, format: .number)
                    .font(.subheadline)
                    .fontWeight(isSelected ? .bold : .regular)
                    .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity, minHeight: 60)
            .background {
                if isSelected {
                    shape.fill(Color.accentColor.opacity(0.15))
                    shape.strokeBorder(Color.accentColor, lineWidth: 2)
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("\(type.title), \(type.summary)"))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: Duration

    /// The durations on offer, plus the entry's own if it is another value.
    private var durationOptions: [Int] {
        var options = Self.durationChoices
        if let minutes = original.durationMinutes, !options.contains(minutes) {
            options.append(minutes)
            options.sort()
        }
        return options
    }

    // MARK: Actions

    private func save() {
        do {
            try LogService(context: modelContext).update(entry, with: draft)
            onChange()
            dismiss()
        } catch {
            showsSaveError = true
        }
    }

    private func delete() {
        do {
            try LogService(context: modelContext).undo(entry)
            onChange()
            dismiss()
        } catch {
            showsSaveError = true
        }
    }
}

/// A row of choices where at most one is selected, and tapping the selected
/// one again clears it. Buttons in a rounded track; the selected one is
/// raised and bold. Stacks vertically at accessibility text sizes.
struct OptionalSegments<Value: Hashable>: View {
    /// What is being chosen, for VoiceOver.
    let label: LocalizedStringResource
    let options: [(value: Value, title: LocalizedStringResource)]
    @Binding var selection: Value?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private static var trackPadding: CGFloat { 2 }
    private static var stackedRadius: CGFloat { 26 }

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 0))
            : AnyLayout(HStackLayout(spacing: 0))
        // A form row is clipped to the row's own rounded shape, so the
        // track and the segments follow it: capsules side by side, rounded
        // rectangles when stacked.
        let stacked = dynamicTypeSize.isAccessibilitySize
        layout {
            ForEach(options, id: \.value) { option in
                segment(option.value, title: option.title)
            }
        }
        .padding(Self.trackPadding)
        .background(
            Color(.tertiarySystemFill),
            in: RoundedRectangle(cornerRadius: stacked ? Self.stackedRadius : .infinity, style: .continuous)
        )
        .listRowInsets(EdgeInsets())
        .listRowBackground(Color.clear)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(Text(label))
    }

    private func segment(_ value: Value, title: LocalizedStringResource) -> some View {
        let isSelected = selection == value
        let shape = RoundedRectangle(
            cornerRadius: dynamicTypeSize.isAccessibilitySize ? Self.stackedRadius - Self.trackPadding : .infinity,
            style: .continuous
        )
        return Button {
            selection = isSelected ? nil : value
        } label: {
            Text(title)
                .font(.subheadline)
                .fontWeight(isSelected ? .bold : .regular)
                .foregroundStyle(.primary)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                .minimumScaleFactor(dynamicTypeSize.isAccessibilitySize ? 1 : 0.8)
                .padding(.horizontal, 4)
                .frame(maxWidth: .infinity, minHeight: 40)
                .background {
                    if isSelected {
                        shape
                            .fill(Color(.raisedSegment))
                            .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
                    }
                }
                .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private extension UIColor {
    /// The raised, selected segment: the system segmented control's colours.
    static let raisedSegment = UIColor { traits in
        traits.userInterfaceStyle == .dark ? .systemGray2 : .systemBackground
    }
}

#Preview {
    let container = try! AppStore.makeContainer(for: AppEnvironment(arguments: ["Kakokite", "-FixtureData"]))
    let entry = try! LogService(context: container.mainContext).entries(onDayOf: .now).last!
    return EntrySheet(target: EntrySheet.Target(entry: entry)) {}
        .modelContainer(container)
}
