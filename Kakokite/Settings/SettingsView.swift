import SwiftUI

/// The Settings sheet (S6): one choice, how the app looks.
struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(Appearance.storageKey) private var storedAppearance: String?

    /// The choice as the picker sees it; unknown stored values read as System.
    private var appearance: Binding<Appearance> {
        Binding {
            Appearance(storedValue: storedAppearance)
        } set: {
            storedAppearance = $0.rawValue
        }
    }

    var body: some View {
        NavigationStack {
            Form {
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
        }
    }
}

#Preview {
    SettingsView()
}
