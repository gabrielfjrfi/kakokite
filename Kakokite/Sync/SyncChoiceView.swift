import SwiftUI

/// The sync choice (S7): asked once, the first time the app opens. It
/// closes when the choice is stored, and not before.
struct SyncChoiceView: View {
    @Environment(SyncController.self) private var sync

    @State private var isTurningOn = false
    @State private var alert: SyncAlert?

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Keep your log in iCloud?")
                            .font(.largeTitle.bold())
                            .accessibilityAddTraits(.isHeader)
                        Text("Kakokite can keep your entries in your own iCloud, so they appear on your other iPhones and come back if you replace this one. Nobody else can read them, including us. You can change this later in Settings.")
                            .font(.body)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    Spacer(minLength: 0)

                    VStack(spacing: 12) {
                        if isTurningOn {
                            ProgressView()
                                .frame(minHeight: 44)
                        }
                        Button("Sync with iCloud") {
                            turnOn()
                        }
                        .buttonStyle(SyncChoiceButtonStyle(isProminent: true))
                        Button("Use on this iPhone only") {
                            sync.chooseDeviceOnly()
                        }
                        .buttonStyle(SyncChoiceButtonStyle(isProminent: false))
                    }
                    .disabled(isTurningOn)
                }
                .padding()
                .padding(.top, 24)
                // Fills the screen, so the buttons sit at the bottom; grows
                // and scrolls when the text is larger than the screen.
                .frame(minHeight: proxy.size.height)
            }
        }
        .background(Color(.appBackground))
        // Whatever went wrong, the entries stay on this iPhone and the
        // question isn't asked again.
        .syncAlert($alert) {
            sync.chooseDeviceOnly()
        }
        .interactiveDismissDisabled()
    }

    private func turnOn() {
        isTurningOn = true
        Task {
            do {
                try await sync.turnOnSync()
            } catch {
                alert = SyncAlert(error)
            }
            isTurningOn = false
        }
    }
}

/// The two buttons, in the palette's colours: the accent for the main one,
/// the surface for the other.
private struct SyncChoiceButtonStyle: ButtonStyle {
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

/// Why turning sync on failed, as told to the user on the sync choice
/// screen and in Settings.
nonisolated enum SyncAlert: Identifiable, Sendable {
    /// This iPhone isn't signed in to iCloud.
    case noAccount
    /// Anything else.
    case failed

    var id: Self { self }

    init(_ error: any Error) {
        self = (error as? SyncError) == .noAccount ? .noAccount : .failed
    }

    var title: LocalizedStringResource {
        switch self {
        case .noAccount: "This iPhone isn't signed in to iCloud"
        case .failed: "iCloud sync couldn't be turned on"
        }
    }

    var message: LocalizedStringResource {
        switch self {
        case .noAccount: "Sign in to iCloud in the Settings app, then turn on iCloud sync in Kakokite's settings. Until then your entries stay on this iPhone."
        case .failed: "Your entries are unchanged. Try again later in Settings."
        }
    }
}

extension View {
    /// Shows the alert for a failed attempt to turn sync on, with an OK
    /// button that runs `onDismiss`.
    func syncAlert(_ alert: Binding<SyncAlert?>, onDismiss: @escaping () -> Void = {}) -> some View {
        self.alert(
            Text((alert.wrappedValue ?? .failed).title),
            isPresented: Binding {
                alert.wrappedValue != nil
            } set: { isPresented in
                if !isPresented {
                    alert.wrappedValue = nil
                }
            },
            presenting: alert.wrappedValue
        ) { _ in
            Button("OK") {
                onDismiss()
            }
        } message: { shown in
            Text(shown.message)
        }
    }
}

#Preview {
    SyncChoiceView()
        .environment(try! AppEnvironment(arguments: ["Kakokite", "-FixtureSyncChoice"]).makeSyncController())
}
