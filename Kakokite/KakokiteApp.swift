import SwiftUI

@main struct KakokiteApp: App {
    private let appEnvironment = AppEnvironment(arguments: ProcessInfo.processInfo.arguments)

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(\.appEnvironment, appEnvironment)
        }
    }
}
