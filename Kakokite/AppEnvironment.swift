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

/// What the fake fiber source says, for the fixture launch arguments.
nonisolated enum FixtureFiberMode: Equatable, Sendable {
    /// Made-up grams for every day of the last year.
    case data
    /// `-FixtureNoHealth`: Apple Health is not connected.
    case notConnected
    /// `-FixtureNoFiber`: connected, but no fiber was found.
    case noData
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

    /// `-StartOnTrends`: the app opens on the Trends tab instead of Log.
    /// Can be combined with any fixture argument; `-StartOnHistory` wins
    /// when both are given.
    let startsOnTrends: Bool

    /// `-StartOnReport`: the app opens on the Trends tab with the Report
    /// screen already pushed. Can be combined with any fixture argument;
    /// `-StartOnHistory` wins when both are given.
    let startsOnReport: Bool

    /// The fake fiber source's mode; nil for real data, which has no fiber
    /// source yet. `-FixtureNoHealth` and `-FixtureNoFiber` use the entries
    /// of `-FixtureData`; every other fixture argument has made-up fiber.
    let fixtureFiber: FixtureFiberMode?

    /// The fake sync choice a fixture launch starts with: `.deviceOnly`
    /// unless `-FixtureSyncOn` (`.iCloud`) or `-FixtureSyncChoice` (nil:
    /// not asked yet, so the sync choice screen shows) is given.
    /// `-FixtureSyncChoice` wins when both are given. Not used with real
    /// data.
    let fixtureSyncChoice: SyncChoice?

    /// Whether the fake iCloud account of a fixture launch is available:
    /// true unless `-FixtureSyncNoAccount` is given. Not used with real
    /// data.
    let fixtureAccountAvailable: Bool

    /// `-StartOnSettings`: the app opens on Log with the Settings sheet
    /// open.
    let startsOnSettings: Bool

    /// Fixture arguments are honoured in Debug builds only. In Release the
    /// mode is always `.none` and the app opens on Log, whatever the
    /// arguments.
    ///
    /// `-FixtureSyncChoice`, `-FixtureSyncOn`, `-FixtureSyncNoAccount` and
    /// `-StartOnSettings` each mean `-FixtureData` when no other fixture
    /// argument is given.
    init(arguments: [String]) {
        #if DEBUG
        startsOnHistory = arguments.contains("-StartOnHistory")
        startsOnTrends = arguments.contains("-StartOnTrends")
        startsOnReport = arguments.contains("-StartOnReport")
        let noHealth = arguments.contains("-FixtureNoHealth")
        let noFiber = arguments.contains("-FixtureNoFiber")
        let syncNotAsked = arguments.contains("-FixtureSyncChoice")
        let syncOn = arguments.contains("-FixtureSyncOn")
        let syncNoAccount = arguments.contains("-FixtureSyncNoAccount")
        startsOnSettings = arguments.contains("-StartOnSettings")
        let impliesData = syncNotAsked || syncOn || syncNoAccount || startsOnSettings
        if arguments.contains("-FixtureEmpty") {
            fixtureMode = .empty
            startsJustLogged = false
        } else if arguments.contains("-FixtureJustLogged") {
            fixtureMode = .data
            startsJustLogged = true
        } else if arguments.contains("-FixtureData") || noHealth || noFiber || impliesData {
            fixtureMode = .data
            startsJustLogged = false
        } else {
            fixtureMode = .none
            startsJustLogged = false
        }
        // The screen is empty with `-FixtureEmpty` because there are no
        // entries, not because there is no fiber.
        if fixtureMode == .none {
            fixtureFiber = nil
        } else if fixtureMode == .empty {
            fixtureFiber = .data
        } else if noHealth {
            fixtureFiber = .notConnected
        } else if noFiber {
            fixtureFiber = .noData
        } else {
            fixtureFiber = .data
        }
        fixtureSyncChoice = syncNotAsked ? nil : syncOn ? .iCloud : .deviceOnly
        fixtureAccountAvailable = !syncNoAccount
        #else
        startsOnHistory = false
        startsOnTrends = false
        startsOnReport = false
        fixtureMode = .none
        startsJustLogged = false
        fixtureFiber = nil
        fixtureSyncChoice = .deviceOnly
        fixtureAccountAvailable = true
        startsOnSettings = false
        #endif
    }

    var usesFakeData: Bool { fixtureMode != .none }
}

extension EnvironmentValues {
    @Entry var appEnvironment = AppEnvironment(arguments: [])
}
