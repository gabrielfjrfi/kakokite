import Foundation
import Testing
@testable import Kakokite

/// What Apple Health's answers mean for Trends. No test here, or anywhere,
/// calls HealthKit.
@Suite(.simulatorOnly) struct FiberAvailabilityTests {

    private let day = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func noAppleHealthIsUnavailableWhateverElse() {
        for needsRequest in [false, true] {
            for grams in [[:], [day: 21.0]] {
                #expect(
                    FiberAvailability.resolve(healthAvailable: false, needsRequest: needsRequest, dailyGrams: grams)
                        == .unavailable
                )
            }
        }
    }

    @Test func needingARequestIsNotConnectedWhateverTheValues() {
        #expect(FiberAvailability.resolve(healthAvailable: true, needsRequest: true, dailyGrams: [:]) == .notConnected)
        #expect(
            FiberAvailability.resolve(healthAvailable: true, needsRequest: true, dailyGrams: [day: 21])
                == .notConnected
        )
    }

    @Test func askedWithNoValuesIsNoData() {
        #expect(FiberAvailability.resolve(healthAvailable: true, needsRequest: false, dailyGrams: [:]) == .noData)
    }

    @Test func askedWithValuesIsAvailableWithThoseValues() {
        let grams = [day: 21.5, day.addingTimeInterval(86_400): 0]

        #expect(
            FiberAvailability.resolve(healthAvailable: true, needsRequest: false, dailyGrams: grams)
                == .available(grams)
        )
    }
}
