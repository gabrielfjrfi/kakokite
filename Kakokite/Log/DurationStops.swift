import Foundation

/// The stops of the duration slider in the entry sheet, left to right: Not
/// set, then the durations on offer, plus the entry's own duration in order
/// if it is another number, so that no stored value is rounded.
nonisolated struct DurationStops: Equatable, Sendable {

    /// The durations on offer, in minutes.
    static let standardChoices = [1, 2, 3, 5, 10, 15, 20, 30, 45, 60]

    /// The durations after Not set, in minutes, shortest first.
    private let durations: [Int]

    /// - Parameter existing: the entry's own duration, nil when unset.
    init(existing: Int?) {
        var durations = Self.standardChoices
        if let existing, !durations.contains(existing) {
            durations.append(existing)
            durations.sort()
        }
        self.durations = durations
    }

    /// The number of stops, Not set included.
    var count: Int { durations.count + 1 }

    /// The duration at a stop. Nil for index 0, which is Not set, and for an
    /// index that isn't a stop.
    func minutes(at index: Int) -> Int? {
        guard index > 0, index < count else { return nil }
        return durations[index - 1]
    }

    /// The stop of a duration. 0 for nil, and for a duration that isn't a
    /// stop.
    func index(of minutes: Int?) -> Int {
        guard let minutes, let index = durations.firstIndex(of: minutes) else { return 0 }
        return index + 1
    }
}
