import SwiftUI

/// Placeholder screen until the first feature plan replaces it.
struct ContentView: View {
    @Environment(\.appEnvironment) private var appEnvironment

    var body: some View {
        ScrollView {
            VStack(spacing: 8) {
                Text("Kakokite")
                    .font(.largeTitle)
                    .accessibilityAddTraits(.isHeader)

                if appEnvironment.usesFakeData {
                    Text("Fake data")
                        .font(.body)
                        .foregroundStyle(.secondary)
                }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .padding()
        }
    }
}

#Preview {
    ContentView()
        .environment(\.appEnvironment, AppEnvironment(arguments: ["Kakokite", "-FixtureData"]))
}
