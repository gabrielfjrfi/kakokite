import SwiftData
import SwiftUI

@main struct KakokiteApp: App {
    private let appEnvironment: AppEnvironment
    /// Built once at launch; it owns the store the screens use. Nil if the
    /// store for the stored sync choice couldn't be opened; the store is
    /// left untouched in that case.
    private let sync: SyncController?
    /// Chosen once at launch: a fake for the fixture arguments, otherwise
    /// none until the app can read Apple Health.
    private let fiberSource: any FiberSource
    /// The chosen appearance, as stored (see `Appearance`).
    @AppStorage(Appearance.storageKey) private var storedAppearance: String?

    init() {
        let arguments = ProcessInfo.processInfo.arguments
        let appEnvironment = AppEnvironment(arguments: arguments)
        self.appEnvironment = appEnvironment
        #if DEBUG
        CloudSchemaSetup.runIfRequested(arguments: arguments, environment: appEnvironment)
        #endif
        self.sync = try? appEnvironment.makeSyncController()
        self.fiberSource = appEnvironment.makeFiberSource()
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if let sync {
                    RootView(sync: sync, appEnvironment: appEnvironment)
                        .environment(\.appEnvironment, appEnvironment)
                        .environment(\.fiberSource, fiberSource)
                } else {
                    StoreErrorView()
                }
            }
            .background(WindowAppearance(colorScheme: Appearance(storedValue: storedAppearance).colorScheme))
        }
    }
}

/// The tab bar, on the store the sync controller is showing, with the
/// Settings sheet and the sync choice above it.
private struct RootView: View {
    let sync: SyncController

    @Environment(\.scenePhase) private var scenePhase
    @State private var selectedTab: AppTab
    @State private var showsSettings: Bool
    /// The sync choice covers the app until the choice is stored.
    @State private var showsSyncChoice = false

    init(sync: SyncController, appEnvironment: AppEnvironment) {
        self.sync = sync
        let firstTab: AppTab = appEnvironment.startsOnHistory ? .history
            : appEnvironment.startsOnTrends || appEnvironment.startsOnReport ? .trends
            : .log
        self._selectedTab = State(initialValue: firstTab)
        self._showsSettings = State(initialValue: appEnvironment.startsOnSettings)
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            Tab("Log", systemImage: "plus.circle", value: AppTab.log) {
                NavigationStack {
                    LogView()
                }
            }
            Tab("History", systemImage: "list.bullet", value: AppTab.history) {
                NavigationStack {
                    HistoryView()
                }
            }
            Tab("Trends", systemImage: "chart.xyaxis.line", value: AppTab.trends) {
                NavigationStack {
                    TrendsView()
                }
            }
        }
        // Every screen reloads when the store is switched.
        .id(ObjectIdentifier(sync.container))
        .modelContainer(sync.container)
        .environment(\.showsSettings, $showsSettings)
        // Above the tab view, so the sheet stays open while the store is
        // switched underneath it.
        .sheet(isPresented: $showsSettings) {
            SettingsView()
        }
        .fullScreenCover(isPresented: $showsSyncChoice) {
            SyncChoiceView()
        }
        .onAppear {
            // At launch the question is simply there: it doesn't slide in
            // over the Log screen.
            guard sync.choice == nil else { return }
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                showsSyncChoice = true
            }
        }
        .onChange(of: sync.choice) { _, choice in
            showsSyncChoice = choice == nil
        }
        .environment(sync)
        .task {
            await sync.refreshAccount()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task {
                    await sync.refreshAccount()
                }
            }
        }
    }
}

extension EnvironmentValues {
    /// Whether the Settings sheet is open; set it to open the sheet.
    @Entry var showsSettings: Binding<Bool> = .constant(false)
}

/// The tabs of the tab bar.
private enum AppTab: Hashable {
    case log, history, trends
}

/// Applies the chosen appearance to the whole window, so everything in it
/// follows at once: the screens, an open sheet and alerts. A nil scheme
/// follows the iPhone's setting.
///
/// `preferredColorScheme` is not enough here: a sheet that is open while the
/// choice changes keeps the scheme it was presented with.
private struct WindowAppearance: UIViewRepresentable {
    let colorScheme: ColorScheme?

    func makeUIView(context: Context) -> WindowStyleView {
        WindowStyleView()
    }

    func updateUIView(_ view: WindowStyleView, context: Context) {
        view.style = UIUserInterfaceStyle(colorScheme)
    }

    final class WindowStyleView: UIView {
        var style: UIUserInterfaceStyle = .unspecified {
            didSet { window?.overrideUserInterfaceStyle = style }
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            window?.overrideUserInterfaceStyle = style
        }
    }
}

/// Shown instead of the app when the store couldn't be opened.
private struct StoreErrorView: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                Text("Your log couldn't be opened.")
                    .font(.title2.bold())
                    .accessibilityAddTraits(.isHeader)
                Text("Your entries have not been deleted. Try restarting your iPhone.")
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding()
        }
        .defaultScrollAnchor(.center)
        .background(Color(.appBackground))
    }
}
