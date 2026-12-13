import SwiftData
import SwiftUI

@main struct KakokiteApp: App {
    private let appEnvironment: AppEnvironment
    /// Built once at launch. Nil if the store couldn't be opened; the store
    /// is left untouched in that case.
    private let container: ModelContainer?

    init() {
        let appEnvironment = AppEnvironment(arguments: ProcessInfo.processInfo.arguments)
        self.appEnvironment = appEnvironment
        self.container = try? AppStore.makeContainer(for: appEnvironment)
    }

    var body: some Scene {
        WindowGroup {
            if let container {
                NavigationStack {
                    LogView()
                }
                .modelContainer(container)
                .environment(\.appEnvironment, appEnvironment)
            } else {
                StoreErrorView()
            }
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
    }
}
