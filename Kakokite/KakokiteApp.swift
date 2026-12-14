import SwiftData
import SwiftUI

@main struct KakokiteApp: App {
    private let appEnvironment: AppEnvironment
    /// Built once at launch. Nil if the store couldn't be opened; the store
    /// is left untouched in that case.
    private let container: ModelContainer?
    /// Chosen once at launch: a fake for the fixture arguments, otherwise
    /// none until the app can read Apple Health.
    private let fiberSource: any FiberSource
    /// The chosen appearance, as stored (see `Appearance`).
    @AppStorage(Appearance.storageKey) private var storedAppearance: String?
    @State private var selectedTab: AppTab

    init() {
        let appEnvironment = AppEnvironment(arguments: ProcessInfo.processInfo.arguments)
        self.appEnvironment = appEnvironment
        self.container = try? AppStore.makeContainer(for: appEnvironment)
        self.fiberSource = appEnvironment.makeFiberSource()
        let firstTab: AppTab = appEnvironment.startsOnHistory ? .history
            : appEnvironment.startsOnTrends || appEnvironment.startsOnReport ? .trends
            : .log
        self._selectedTab = State(initialValue: firstTab)
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if let container {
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
                    .modelContainer(container)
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
