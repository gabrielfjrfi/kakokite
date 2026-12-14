import SwiftUI

/// What the app knows about fiber for a range of days.
nonisolated enum FiberAvailability: Equatable, Sendable {
    case unavailable      // no source in this build: show no fiber card
    case notConnected     // S4-nohealth
    case noData           // S4-nofiber (connected, nothing found, or denied)
    case available([Date: Double])   // grams per start-of-day
}

/// Where daily fiber comes from. Fiber is never stored: it is asked for
/// each time Trends loads.
nonisolated protocol FiberSource: Sendable {
    /// Daily totals for the days in `range`, keyed by start of day.
    func availability(for range: DateInterval, calendar: Calendar) async -> FiberAvailability
    /// Asks for read access. Does nothing in the fakes.
    func connect() async
}

/// The source for real data until the app can read Apple Health: there is
/// no fiber, and Trends shows no fiber card.
nonisolated struct UnavailableFiberSource: FiberSource {
    func availability(for range: DateInterval, calendar: Calendar) async -> FiberAvailability {
        .unavailable
    }

    func connect() async {}
}

extension AppEnvironment {
    /// The fiber source for this launch: a fake for the fixture arguments
    /// (Debug only), otherwise none.
    func makeFiberSource() -> any FiberSource {
        #if DEBUG
        if let fixtureFiber {
            return FixtureFiberSource(mode: fixtureFiber)
        }
        #endif
        return UnavailableFiberSource()
    }
}

extension EnvironmentValues {
    @Entry var fiberSource: any FiberSource = UnavailableFiberSource()
}
