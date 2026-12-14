import SwiftData
import SwiftUI

/// The entry sheet. For an entry (S3-edit): correct its time and type, fill
/// in the optional details, or delete it. For a new entry (S3-new): the same
/// form with no type chosen yet, for a movement that wasn't logged at the
/// time. Nothing is written until Save.
struct EntrySheet: View {

    /// What a sheet is open for.
    enum Mode {
        /// An entry that exists.
        case edit(Target)
        /// A missed entry, added afterwards.
        case new
    }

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

    /// The entry being edited; nil for a new entry.
    private let entry: Entry?
    /// Called after the entry was saved, added or deleted, before the sheet
    /// closes.
    private let onChange: () -> Void

    /// The values the sheet opened with. State, so that a new entry's
    /// starting time stays the same for as long as the sheet is open.
    @State private var original: EntryDraft
    @State private var draft: EntryDraft
    /// The type chosen for a new entry; nil until one is. Unused when
    /// editing, where the draft always has the entry's type.
    @State private var newEntryType: StoolType?
    @State private var showsDeleteConfirmation = false
    @State private var showsDiscardConfirmation = false
    @State private var showsSaveError = false

    @ScaledMetric private var typeImageSize: CGFloat = 30

    /// The durations on offer, in minutes.
    private static let durationChoices = [1, 2, 3, 5, 10, 15, 20, 30, 45, 60]

    init(target: Target, onChange: @escaping () -> Void) {
        self.init(mode: .edit(target), onChange: onChange)
    }

    init(mode: Mode, onChange: @escaping () -> Void) {
        let draft: EntryDraft
        switch mode {
        case .edit(let target):
            self.entry = target.entry
            draft = target.draft
        case .new:
            self.entry = nil
            // The type here is never shown or saved: Save needs a choice.
            draft = EntryDraft(date: .now, stoolType: .type4, note: "")
        }
        self.onChange = onChange
        self._original = State(initialValue: draft)
        self._draft = State(initialValue: draft)
    }

    private var isNew: Bool { entry == nil }

    /// A new entry counts as changed once anything was chosen or typed,
    /// whichever type that is.
    private var hasChanges: Bool {
        draft != original || (isNew && newEntryType != nil)
    }

    /// The type shown as selected; nil while a new entry has none.
    private var selectedType: StoolType? {
        isNew ? newEntryType : draft.stoolType
    }

    private var typeSelection: Binding<StoolType?> {
        Binding {
            selectedType
        } set: { type in
            guard let type else { return }
            draft.stoolType = type
            if isNew {
                newEntryType = type
            }
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    DatePicker("Time", selection: $draft.date, in: ...Date.now)
                }
                .listRowBackground(Color(.appSurface))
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
                .listRowBackground(Color(.appSurface))
                if !isNew {
                    deleteSection
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(.appBackground))
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(isNew ? Text("New entry") : Text("Entry details"))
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
                    Button {
                        save()
                    } label: {
                        // On the accent: near-white on the brown in Light
                        // Mode, near-black on the light brown in Dark Mode.
                        // Unavailable, it has no accent behind it and keeps
                        // the system's dimmed text.
                        if selectedType == nil {
                            Text("Save")
                        } else {
                            Text("Save")
                                .foregroundStyle(Color(.appBackground))
                        }
                    }
                    .buttonStyle(.glassProminent)
                    .tint(.accentColor)
                    .disabled(selectedType == nil)
                }
            }
            .alert("That couldn't be saved. Try again.", isPresented: $showsSaveError) {
                Button("OK") {}
            }
        }
        .interactiveDismissDisabled(hasChanges)
    }

    // MARK: Delete

    private var deleteSection: some View {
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
        .listRowBackground(Color(.appSurface))
    }

    // MARK: Type

    @ViewBuilder private var typeSection: some View {
        if dynamicTypeSize.isAccessibilitySize {
            Section {
                // The row shows the short title, which fits; the menu and
                // the line underneath give the description.
                Picker(selection: typeSelection) {
                    if selectedType == nil {
                        Text("Choose a type").tag(StoolType?.none)
                    }
                    ForEach(StoolType.allCases) { type in
                        Text("\(type.title), \(type.summary)").tag(StoolType?.some(type))
                    }
                } label: {
                    Text("Type")
                } currentValueLabel: {
                    if let selectedType {
                        Text(selectedType.title)
                    } else {
                        // The row's value is one line that can't wrap or
                        // shrink, and "Choose a type" doesn't fit in it at
                        // these sizes. The line underneath says it in full.
                        Text("Choose")
                    }
                }
            } footer: {
                if let selectedType {
                    Text(selectedType.summary)
                } else {
                    Text("Choose a type")
                }
            }
            .listRowBackground(Color(.appSurface))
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
                if let selectedType {
                    // The buttons say the same to VoiceOver.
                    Text("\(selectedType.title) · \(selectedType.summary)")
                        .font(.subheadline)
                        .foregroundStyle(Color(.label))
                        .accessibilityHidden(true)
                } else {
                    Text("Choose a type")
                        .font(.subheadline)
                        .foregroundStyle(Color(.label))
                }
            }
            .listRowBackground(Color(.appSurface))
        }
    }

    /// One of the seven equal buttons. The selected one has an outline, a
    /// tinted background and a bold number, so it isn't told by colour alone.
    private func typeButton(_ type: StoolType) -> some View {
        let isSelected = selectedType == type
        let shape = RoundedRectangle(cornerRadius: 12)
        return Button {
            typeSelection.wrappedValue = type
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
                    shape.fill(Color(.accentTint))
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
            let service = LogService(context: modelContext)
            if let entry {
                try service.update(entry, with: draft)
            } else {
                guard newEntryType != nil else { return }
                try service.add(draft)
            }
            onChange()
            dismiss()
        } catch {
            showsSaveError = true
        }
    }

    private func delete() {
        guard let entry else { return }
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
            Color(.appTrack),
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
