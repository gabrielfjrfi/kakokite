import SwiftUI

/// Which fake data, if any, the app was launched with.
nonisolated enum FixtureMode: Equatable, Sendable {
    /// Real data.
    case none
    /// `-FixtureData` or `-FixtureJustLogged`: made-up entries.
    case data
    /// `-FixtureEmpty`: no entries.
    case empty
}

/// Launch-time configuration, parsed once from the process arguments.
nonisolated struct AppEnvironment: Equatable, Sendable {
    let fixtureMode: FixtureMode

    /// `-FixtureJustLogged`: the Log screen opens as if a type 4 movement
    /// had just been logged, with the confirmation kept on screen.
    let startsJustLogged: Bool

    /// `-StartOnHistory`: the app opens on the History tab instead of Log.
    /// Can be combined with any fixture argument.
    let startsOnHistory: Bool

    /// Fixture arguments are honoured in Debug builds only. In Release the
    /// mode is always `.none` and the app opens on Log, whatever the
    /// arguments.
    init(arguments: [String]) {
        #if DEBUG
        startsOnHistory = arguments.contains("-StartOnHistory")
        if arguments.contains("-FixtureEmpty") {
            fixtureMode = .empty
            startsJustLogged = false
        } else if arguments.contains("-FixtureJustLogged") {
            fixtureMode = .data
            startsJustLogged = true
        } else if arguments.contains("-FixtureData") {
            fixtureMode = .data
            startsJustLogged = false
        } else {
            fixtureMode = .none
            startsJustLogged = false
        }
        #else
        startsOnHistory = false
        fixtureMode = .none
        startsJustLogged = false
        #endif
    }

    var usesFakeData: Bool { fixtureMode != .none }
}

extension EnvironmentValues {
    @Entry var appEnvironment = AppEnvironment(arguments: [])
}
