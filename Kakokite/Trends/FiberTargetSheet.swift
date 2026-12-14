import SwiftUI

/// The user's own daily fiber target, in whole grams. A preference, kept in
/// UserDefaults.
nonisolated enum FiberTarget {
    static let storageKey = "fiberTargetGrams"
    static let defaultGrams = 30
    static let allowed = 5...80

    /// A stored value outside the allowed range is brought back into it.
    static func clamped(_ grams: Int) -> Int {
        min(max(grams, allowed.lowerBound), allowed.upperBound)
    }
}

/// The Fiber target sheet: one stepper. The choice is stored as it changes;
/// Done closes the sheet.
struct FiberTargetSheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(FiberTarget.storageKey) private var storedTarget = FiberTarget.defaultGrams

    private var target: Binding<Int> {
        Binding {
            FiberTarget.clamped(storedTarget)
        } set: {
            storedTarget = FiberTarget.clamped($0)
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Stepper(value: target, in: FiberTarget.allowed, step: 1) {
                        Text("\(TrendsFormat.grams(Double(target.wrappedValue))) per day")
                            .monospacedDigit()
                            .accessibilityLabel(
                                Text("\(TrendsFormat.grams(Double(target.wrappedValue), spoken: true)) per day")
                            )
                    }
                } footer: {
                    Text("Your own daily target, in grams.")
                }
                .listRowBackground(Color(.appSurface))
            }
            .scrollContentBackground(.hidden)
            .background(Color(.appBackground))
            .navigationTitle("Fiber target")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    FiberTargetSheet()
}
