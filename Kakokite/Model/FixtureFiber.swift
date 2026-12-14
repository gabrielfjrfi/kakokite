#if DEBUG
import Foundation

/// Made-up fiber for the fixture launch arguments. Never Apple Health.
actor FixtureFiberSource: FiberSource {
    private var mode: FixtureFiberMode
    /// Nil follows the clock.
    private let fixedNow: Date?

    /// How many days back from today have a value (or a gap).
    static let dayCount = 365
    /// Every value lies in this range, in grams.
    static let gramsRange: ClosedRange<Double> = 12...34

    /// `now` fixes "today" for tests; left out, it is the current time at
    /// each call.
    init(mode: FixtureFiberMode, now: Date? = nil) {
        self.mode = mode
        self.fixedNow = now
    }

    func availability(for range: DateInterval, calendar: Calendar) async -> FiberAvailability {
        switch mode {
        case .notConnected:
            return .notConnected
        case .noData:
            return .noData
        case .data:
            let all = Self.grams(now: fixedNow ?? .now, calendar: calendar)
            return .available(all.filter { $0.key >= range.start && $0.key < range.end })
        }
    }

    /// The fake has nothing to ask: not connected simply becomes connected,
    /// so the Connect button can be shown working.
    func connect() async {
        if mode == .notConnected {
            mode = .data
        }
    }

    /// Whole grams for today and the 364 days before, keyed by start of
    /// day, with one day in ten missing. Deterministic: the same `now` and
    /// calendar always give the same values.
    static func grams(now: Date, calendar: Calendar = .current) -> [Date: Double] {
        let startOfToday = calendar.startOfDay(for: now)
        var grams: [Date: Double] = [:]
        for daysAgo in 0..<dayCount {
            // Day 3, 13, 23 … has no value.
            guard daysAgo % 10 != 3,
                  let stepped = calendar.date(byAdding: .day, value: -daysAgo, to: startOfToday) else { continue }
            // A fixed scramble of the day number: looks uneven, repeats
            // every 23 days, and stays within `gramsRange`.
            let step = (daysAgo * 37 + 11) % 23
            grams[calendar.startOfDay(for: stepped)] = gramsRange.lowerBound + Double(step)
        }
        return grams
    }
}
#endif
