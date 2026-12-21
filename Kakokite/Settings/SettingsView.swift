import SwiftUI

/// The Settings sheet (S6): whether entries sync with iCloud, and how the
/// app looks.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(SyncController.self) private var sync
    @AppStorage(Appearance.storageKey) private var storedAppearance: String?

    /// What the switch shows while sync is being turned on or off; nil the
    /// rest of the time, when it shows the stored choice.
    @State private var pendingSync: Bool?
    @State private var syncAlert: SyncAlert?

    /// The choice as the picker sees it; unknown stored values read as System.
    private var appearance: Binding<Appearance> {
        Binding {
            Appearance(storedValue: storedAppearance)
        } set: {
            storedAppearance = $0.rawValue
        }
    }

    /// The switch: the stored choice, and on a change, turning sync on or
    /// off. It goes back to the stored choice when that fails.
    private var syncIsOn: Binding<Bool> {
        Binding {
            pendingSync ?? (sync.choice == .iCloud)
        } set: { isOn in
            guard pendingSync == nil, isOn != (sync.choice == .iCloud) else { return }
            pendingSync = isOn
            Task {
                do {
                    if isOn {
                        try await sync.turnOnSync()
                    } else {
                        try sync.turnOffSync()
                    }
                } catch {
                    syncAlert = SyncAlert(error)
                }
                pendingSync = nil
            }
        }
    }

    private var syncFooter: LocalizedStringResource {
        if sync.choice != .iCloud {
            "Your entries are kept on this iPhone only."
        } else if sync.accountAvailable {
            "Your entries are kept in your iCloud and appear on your other iPhones signed in to the same Apple Account. Turning this off keeps your entries on this iPhone and leaves the copy in iCloud."
        } else {
            "This iPhone isn't signed in to iCloud. Sign in to iCloud in the Settings app to see and sync your entries."
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Sync with iCloud", isOn: syncIsOn)
                        .tint(.accentColor)
                        .disabled(pendingSync != nil)
                } header: {
                    Text("iCloud sync")
                } footer: {
                    Text(syncFooter)
                }
                .listRowBackground(Color(.appSurface))

                Section {
                    Picker("Appearance", selection: appearance) {
                        ForEach(Appearance.allCases) { appearance in
                            Text(appearance.title).tag(appearance)
                        }
                    }
                    .pickerStyle(.inline)
                    // The label is the section header; as a row of its own
                    // it would look like a fourth option.
                    .labelsHidden()
                } header: {
                    Text("Appearance")
                } footer: {
                    Text("System follows your iPhone's setting.")
                }
                .listRowBackground(Color(.appSurface))
            }
            .scrollContentBackground(.hidden)
            .background(Color(.appBackground))
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .syncAlert($syncAlert)
            .task {
                await sync.refreshAccount()
            }
        }
    }
}

#Preview {
    SettingsView()
        .environment(try! AppEnvironment(arguments: ["Kakokite", "-FixtureData"]).makeSyncController())
}
