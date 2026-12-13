import SwiftUI

/// Which fake data, if any, the app was launched with.
nonisolated enum FixtureMode: Equatable, Sendable {
    /// Real data.
    case none
    /// `-FixtureData`: made-up entries.
    case data
    /// `-FixtureEmpty`: no entries.
    case empty
}

/// Launch-time configuration, parsed once from the process arguments.
nonisolated struct AppEnvironment: Equatable, Sendable {
    let fixtureMode: FixtureMode

    /// Fixture arguments are honoured in Debug builds only. In Release the
    /// mode is always `.none`, whatever the arguments.
    init(arguments: [String]) {
        #if DEBUG
        if arguments.contains("-FixtureEmpty") {
            fixtureMode = .empty
        } else if arguments.contains("-FixtureData") {
            fixtureMode = .data
        } else {
            fixtureMode = .none
        }
        #else
        fixtureMode = .none
        #endif
    }

    var usesFakeData: Bool { fixtureMode != .none }
}

extension EnvironmentValues {
    @Entry var appEnvironment = AppEnvironment(arguments: [])
}
