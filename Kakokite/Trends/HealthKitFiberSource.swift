import Foundation
import HealthKit

/// Daily dietary fiber read from Apple Health. The only file that imports
/// HealthKit. Read only: the app asks for no write access and writes
/// nothing. Values and errors are never logged or shown as text.
nonisolated struct HealthKitFiberSource: FiberSource {
    private let store = HKHealthStore()
    private let fiber = HKQuantityType(.dietaryFiber)

    func availability(for range: DateInterval, calendar: Calendar) async -> FiberAvailability {
        guard HKHealthStore.isHealthDataAvailable() else {
            return FiberAvailability.resolve(healthAvailable: false, needsRequest: false, dailyGrams: [:])
        }
        do {
            let status = try await store.statusForAuthorizationRequest(toShare: [], read: [fiber])
            guard status == .unnecessary else {
                return FiberAvailability.resolve(healthAvailable: true, needsRequest: true, dailyGrams: [:])
            }
            let grams = try await dailyGrams(for: range, calendar: calendar)
            return FiberAvailability.resolve(healthAvailable: true, needsRequest: false, dailyGrams: grams)
        } catch {
            // Apple Health does not say why; `S4-nofiber` explains what to
            // check.
            return .noData
        }
    }

    func connect() async {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        // Whether access was given is not revealed; the next load shows
        // what can be read.
        try? await store.requestAuthorization(toShare: [], read: [fiber])
    }

    /// The sum of each day's samples in grams, keyed by start of day. Days
    /// without a sample are left out.
    private func dailyGrams(for range: DateInterval, calendar: Calendar) async throws -> [Date: Double] {
        let descriptor = HKStatisticsCollectionQueryDescriptor(
            predicate: .quantitySample(
                type: fiber,
                predicate: HKQuery.predicateForSamples(withStart: range.start, end: range.end, options: .strictStartDate)
            ),
            options: .cumulativeSum,
            anchorDate: calendar.startOfDay(for: range.start),
            intervalComponents: DateComponents(day: 1)
        )
        let collection = try await descriptor.result(for: store)
        var grams: [Date: Double] = [:]
        collection.enumerateStatistics(from: range.start, to: range.end) { statistics, _ in
            if let sum = statistics.sumQuantity() {
                grams[calendar.startOfDay(for: statistics.startDate), default: 0] += sum.doubleValue(for: .gram())
            }
        }
        return grams
    }
}
