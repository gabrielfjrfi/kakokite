import Foundation
import SwiftData
import Testing
@testable import Kakokite

@MainActor struct FixtureDataTests {

    private func fixedNoon() throws -> (now: Date, calendar: Calendar) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Madrid"))
        let now = try #require(calendar.date(from: DateComponents(year: 2026, month: 6, day: 15, hour: 12)))
        return (now, calendar)
    }

    @Test func coversAllTypesAndNeverTheFuture() throws {
        let (now, calendar) = try fixedNoon()

        let entries = FixtureData.entries(now: now, calendar: calendar)
        let again = FixtureData.entries(now: now, calendar: calendar)

        #expect(Set(entries.map(\.stoolType)) == Set(StoolType.allCases))
        #expect(entries.allSatisfy { $0.date <= now })
        #expect(entries.filter { calendar.isDate($0.date, inSameDayAs: now) }.count == 2)
        #expect(entries.map(\.date) == again.map(\.date))
        #expect(entries.map(\.stoolType) == again.map(\.stoolType))
    }

    @Test func emptyFixtureHasNoEntries() throws {
        let (now, _) = try fixedNoon()

        let empty = try AppStore.makeContainer(for: AppEnvironment(arguments: ["Kakokite", "-FixtureEmpty"]), now: now)
        #expect(try empty.mainContext.fetchCount(FetchDescriptor<Entry>()) == 0)

        let data = try AppStore.makeContainer(for: AppEnvironment(arguments: ["Kakokite", "-FixtureData"]), now: now)
        #expect(try data.mainContext.fetchCount(FetchDescriptor<Entry>()) == FixtureData.entries(now: now).count)
    }
}
