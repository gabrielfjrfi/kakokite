import SwiftUI

/// What the app knows about fiber for a range of days.
nonisolated enum FiberAvailability: Equatable, Sendable {
    case unavailable      // no Apple Health on this device: show no fiber card
    case notConnected     // S4-nohealth
    case noData           // S4-nofiber (connected, nothing found, or denied)
    case available([Date: Double])   // grams per start-of-day

    /// What Apple Health's answers mean, kept apart from HealthKit so that
    /// it can be tested. `dailyGrams` is only looked at when Apple Health
    /// is there and access has been asked for; Apple Health does not reveal
    /// whether reading was allowed, so denied and nothing found are both
    /// `.noData`.
    static func resolve(
        healthAvailable: Bool,
        needsRequest: Bool,
        dailyGrams: [Date: Double]
    ) -> FiberAvailability {
        guard healthAvailable else { return .unavailable }
        guard !needsRequest else { return .notConnected }
        return dailyGrams.isEmpty ? .noData : .available(dailyGrams)
    }
}

/// Where daily fiber comes from. Fiber is never stored: it is asked for
/// each time Trends loads.
nonisolated protocol FiberSource: Sendable {
    /// Daily totals for the days in `range`, keyed by start of day.
    func availability(for range: DateInterval, calendar: Calendar) async -> FiberAvailability
    /// Asks for read access. Does nothing in the fakes.
    func connect() async
}

/// A source with no fiber, for previews and tests: Trends shows no fiber
/// card.
nonisolated struct UnavailableFiberSource: FiberSource {
    func availability(for range: DateInterval, calendar: Calendar) async -> FiberAvailability {
        .unavailable
    }

    func connect() async {}
}

extension AppEnvironment {
    /// The fiber source for this launch: a fake for the fixture arguments
    /// (Debug only), which never touches Apple Health; otherwise Apple
    /// Health.
    func makeFiberSource() -> any FiberSource {
        #if DEBUG
        if let fixtureFiber {
            return FixtureFiberSource(mode: fixtureFiber)
        }
        #endif
        return HealthKitFiberSource()
    }
}

extension EnvironmentValues {
    @Entry var fiberSource: any FiberSource = UnavailableFiberSource()
}
