import Foundation
import Testing
@testable import Kakokite

@Suite(.simulatorOnly) struct FixtureFiberTests {

    private func fixedNoon() throws -> (now: Date, calendar: Calendar) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Madrid"))
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 6, day: 15, hour: 12)))
        return (now, calendar)
    }

    @Test func deterministicForAFixedNow() throws {
        let (now, calendar) = try fixedNoon()

        let grams = FixtureFiberSource.grams(now: now, calendar: calendar)
        let again = FixtureFiberSource.grams(now: now, calendar: calendar)
        let laterThatDay = FixtureFiberSource.grams(now: now.addingTimeInterval(3600), calendar: calendar)

        #expect(grams == again)
        #expect(grams == laterThatDay)
    }

    @Test func valuesWithinBoundsForTheLastYearWithGaps() throws {
        let (now, calendar) = try fixedNoon()
        let today = calendar.startOfDay(for: now)
        let oldest = try #require(calendar.date(byAdding: .day, value: -364, to: today))

        let grams = FixtureFiberSource.grams(now: now, calendar: calendar)

        #expect(grams.values.allSatisfy { FixtureFiberSource.gramsRange.contains($0) })
        #expect(grams.values.min() == 12)
        #expect(grams.values.max() == 34)
        // Keyed by start of day, none later than today or older than a year.
        #expect(grams.keys.allSatisfy { calendar.startOfDay(for: $0) == $0 })
        #expect(grams.keys.max() == today)
        #expect(grams.keys.min() == calendar.startOfDay(for: oldest))
        // Roughly one day in ten is missing.
        let missing = 365 - grams.count
        #expect((30...43).contains(missing))
    }

    @Test func dataModeAnswersOnlyForTheDaysAsked() async throws {
        let (now, calendar) = try fixedNoon()
        let source = FixtureFiberSource(mode: .data, now: now)
        let interval = TrendsRange.fourWeeks.interval(endingOn: now, calendar: calendar)

        let availability = await source.availability(for: interval, calendar: calendar)

        guard case .available(let grams) = availability else {
            Issue.record("Expected fiber to be available")
            return
        }
        #expect(!grams.isEmpty)
        #expect(grams.count < 28)
        #expect(grams.keys.allSatisfy { $0 >= interval.start && $0 < interval.end })
        let all = FixtureFiberSource.grams(now: now, calendar: calendar)
        #expect(grams.allSatisfy { all[$0.key] == $0.value })
    }

    @Test func notConnectedBecomesDataAfterConnect() async throws {
        let (now, calendar) = try fixedNoon()
        let source = FixtureFiberSource(mode: .notConnected, now: now)
        let interval = TrendsRange.fourWeeks.interval(endingOn: now, calendar: calendar)

        #expect(await source.availability(for: interval, calendar: calendar) == .notConnected)

        await source.connect()

        let connected = await source.availability(for: interval, calendar: calendar)
        let data = await FixtureFiberSource(mode: .data, now: now).availability(for: interval, calendar: calendar)
        #expect(connected == data)
        #expect(connected != .notConnected)
    }

    @Test func noDataStaysNoDataAfterConnect() async throws {
        let (now, calendar) = try fixedNoon()
        let source = FixtureFiberSource(mode: .noData, now: now)
        let interval = TrendsRange.fourWeeks.interval(endingOn: now, calendar: calendar)

        await source.connect()

        #expect(await source.availability(for: interval, calendar: calendar) == .noData)
    }

    @Test func unavailableSourceIsAlwaysUnavailable() async throws {
        let (now, calendar) = try fixedNoon()
        let source = UnavailableFiberSource()
        let interval = TrendsRange.year.interval(endingOn: now, calendar: calendar)

        await source.connect()

        #expect(await source.availability(for: interval, calendar: calendar) == .unavailable)
    }
}
