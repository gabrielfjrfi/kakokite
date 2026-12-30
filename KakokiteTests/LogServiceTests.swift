import Foundation
import SwiftData
import Testing
@testable import Kakokite

@Suite(.simulatorOnly) @MainActor struct LogServiceTests {

    private func makeService() throws -> (LogService, ModelContainer) {
        let container = try AppStore.makeContainer(for: AppEnvironment(arguments: ["Kakokite", "-FixtureEmpty"]))
        return (LogService(context: container.mainContext), container)
    }

    @Test func logInsertsEntryWithTypeAndDate() throws {
        let (service, container) = try makeService()
        let date = Date(timeIntervalSince1970: 1_800_000_000)

        try service.log(.type3, at: date)

        let entries = try container.mainContext.fetch(FetchDescriptor<Entry>())
        #expect(entries.count == 1)
        let entry = try #require(entries.first)
        #expect(entry.stoolType == .type3)
        #expect(entry.date == date)
        #expect(entry.urgencyRaw == nil)
        #expect(entry.painRaw == nil)
        #expect(entry.blood == nil)
        #expect(entry.colourRaw == nil)
        #expect(entry.sizeRaw == nil)
        #expect(entry.durationMinutes == nil)
        #expect(entry.note == nil)
    }

    @Test func undoRemovesOnlyThatEntry() throws {
        let (service, container) = try makeService()
        let first = try service.log(.type2, at: Date(timeIntervalSince1970: 1_800_000_000))
        let second = try service.log(.type5, at: Date(timeIntervalSince1970: 1_800_000_600))
        let firstID = first.id

        try service.undo(second)

        let entries = try container.mainContext.fetch(FetchDescriptor<Entry>())
        #expect(entries.map(\.id) == [firstID])
        #expect(entries.first?.stoolType == .type2)
    }

    @Test func entriesOnDayAreThatDayOnlyNewestFirst() throws {
        // The container must outlive the context, so it is kept to the end.
        let (service, container) = try makeService()
        defer { withExtendedLifetime(container) {} }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Madrid"))

        func date(day: Int, hour: Int, minute: Int) throws -> Date {
            try #require(calendar.date(from: DateComponents(year: 2026, month: 6, day: day, hour: hour, minute: minute)))
        }
        try service.log(.type1, at: date(day: 14, hour: 23, minute: 59))
        try service.log(.type2, at: date(day: 15, hour: 8, minute: 0))
        try service.log(.type3, at: date(day: 15, hour: 0, minute: 0))
        try service.log(.type4, at: date(day: 15, hour: 20, minute: 0))
        try service.log(.type5, at: date(day: 16, hour: 0, minute: 0))

        let today = try service.entries(onDayOf: date(day: 15, hour: 12, minute: 0), calendar: calendar)

        #expect(today.map(\.stoolType) == [.type4, .type2, .type3])
        #expect(try today.map(\.date) == [
            date(day: 15, hour: 20, minute: 0),
            date(day: 15, hour: 8, minute: 0),
            date(day: 15, hour: 0, minute: 0),
        ])
    }

    @Test func entriesPersistAcrossContainers() throws {
        let folder = FileManager.default.temporaryDirectory
            .appending(path: "KakokiteTests-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "test.store")
        let date = Date(timeIntervalSince1970: 1_800_000_000)

        let loggedID: UUID
        do {
            let container = try AppStore.makeContainer(at: url)
            let entry = try LogService(context: container.mainContext).log(.type6, at: date)
            loggedID = entry.id
        }

        let reopened = try AppStore.makeContainer(at: url)
        let entries = try reopened.mainContext.fetch(FetchDescriptor<Entry>())
        #expect(entries.count == 1)
        let entry = try #require(entries.first)
        #expect(entry.id == loggedID)
        #expect(entry.date == date)
        #expect(entry.stoolType == .type6)
    }

    @Test func updateSavesEveryField() throws {
        let (service, container) = try makeService()
        let entry = try service.log(.type3, at: Date(timeIntervalSince1970: 1_800_000_000))
        let newDate = Date(timeIntervalSince1970: 1_799_990_000)
        let draft = EntryDraft(
            date: newDate,
            stoolType: .type5,
            urgency: .mild,
            pain: .severe,
            blood: true,
            colour: .green,
            size: .large,
            durationMinutes: 15,
            note: "  With a note  "
        )

        try service.update(entry, with: draft, now: Date(timeIntervalSince1970: 1_800_000_100))

        #expect(!container.mainContext.hasChanges)
        let entries = try container.mainContext.fetch(FetchDescriptor<Entry>())
        #expect(entries.count == 1)
        let saved = try #require(entries.first)
        #expect(saved.date == newDate)
        #expect(saved.stoolType == .type5)
        #expect(saved.urgencyRaw == "mild")
        #expect(saved.painRaw == "severe")
        #expect(saved.blood == true)
        #expect(saved.colourRaw == "green")
        #expect(saved.sizeRaw == "large")
        #expect(saved.durationMinutes == 15)
        #expect(saved.note == "With a note")
    }

    @Test func updateRefusesAFutureDateAndChangesNothing() throws {
        let (service, container) = try makeService()
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let entry = try service.log(.type3, at: date)
        var draft = EntryDraft(entry: entry)
        draft.date = Date(timeIntervalSince1970: 1_800_000_101)
        draft.stoolType = .type7
        draft.pain = .mild
        draft.note = "Not saved"

        #expect(throws: LogError.dateInFuture) {
            try service.update(entry, with: draft, now: Date(timeIntervalSince1970: 1_800_000_100))
        }

        #expect(!container.mainContext.hasChanges)
        let saved = try #require(try container.mainContext.fetch(FetchDescriptor<Entry>()).first)
        #expect(saved.date == date)
        #expect(saved.stoolType == .type3)
        #expect(saved.painRaw == nil)
        #expect(saved.note == nil)
    }

    @Test func updateMovingAnEntryToYesterdayRemovesItFromToday() throws {
        let (service, container) = try makeService()
        defer { withExtendedLifetime(container) {} }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Madrid"))
        let today = try #require(calendar.date(from: DateComponents(year: 2026, month: 6, day: 15, hour: 12)))
        let yesterday = try #require(calendar.date(from: DateComponents(year: 2026, month: 6, day: 14, hour: 22)))
        let moved = try service.log(.type1, at: today.addingTimeInterval(-3600))
        try service.log(.type2, at: today.addingTimeInterval(-7200))

        var draft = EntryDraft(entry: moved)
        draft.date = yesterday
        try service.update(moved, with: draft, now: today)

        #expect(try service.entries(onDayOf: today, calendar: calendar).map(\.stoolType) == [.type2])
        #expect(try service.entries(onDayOf: yesterday, calendar: calendar).map(\.stoolType) == [.type1])
    }

    @Test func addSavesEveryFieldOfTheDraft() throws {
        let (service, container) = try makeService()
        let date = Date(timeIntervalSince1970: 1_799_990_000)
        let draft = EntryDraft(
            date: date,
            stoolType: .type3,
            urgency: .moderate,
            pain: .mild,
            blood: false,
            colour: .lightBrown,
            size: .small,
            durationMinutes: 10,
            note: "  Added later  "
        )

        let added = try service.add(draft, now: Date(timeIntervalSince1970: 1_800_000_000))

        #expect(!container.mainContext.hasChanges)
        let entries = try container.mainContext.fetch(FetchDescriptor<Entry>())
        #expect(entries.count == 1)
        let saved = try #require(entries.first)
        #expect(saved.id == added.id)
        #expect(saved.date == date)
        #expect(saved.stoolType == .type3)
        #expect(saved.urgencyRaw == "moderate")
        #expect(saved.painRaw == "mild")
        #expect(saved.blood == false)
        #expect(saved.colourRaw == "lightBrown")
        #expect(saved.sizeRaw == "small")
        #expect(saved.durationMinutes == 10)
        #expect(saved.note == "Added later")
    }

    @Test func addRefusesAFutureDateAndAddsNothing() throws {
        let (service, container) = try makeService()
        let draft = EntryDraft(date: Date(timeIntervalSince1970: 1_800_000_101), stoolType: .type4, note: "")

        #expect(throws: LogError.dateInFuture) {
            try service.add(draft, now: Date(timeIntervalSince1970: 1_800_000_100))
        }

        #expect(!container.mainContext.hasChanges)
        #expect(try container.mainContext.fetch(FetchDescriptor<Entry>()).isEmpty)
    }

    @Test func allEntriesAreNewestFirst() throws {
        let (service, container) = try makeService()
        defer { withExtendedLifetime(container) {} }
        try service.log(.type2, at: Date(timeIntervalSince1970: 1_800_000_000))
        try service.log(.type5, at: Date(timeIntervalSince1970: 1_790_000_000))
        try service.add(
            EntryDraft(date: Date(timeIntervalSince1970: 1_795_000_000), stoolType: .type7, note: ""),
            now: Date(timeIntervalSince1970: 1_800_000_100)
        )

        let all = try service.allEntries()

        #expect(all.map(\.stoolType) == [.type2, .type7, .type5])
        #expect(all.map(\.date) == [
            Date(timeIntervalSince1970: 1_800_000_000),
            Date(timeIntervalSince1970: 1_795_000_000),
            Date(timeIntervalSince1970: 1_790_000_000),
        ])
    }

    @Test func entriesInIntervalAreThoseOnlyOldestFirst() throws {
        let (service, container) = try makeService()
        defer { withExtendedLifetime(container) {} }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Madrid"))

        func date(day: Int, hour: Int, minute: Int) throws -> Date {
            try #require(calendar.date(from: DateComponents(year: 2026, month: 6, day: day, hour: hour, minute: minute)))
        }
        try service.log(.type1, at: date(day: 9, hour: 23, minute: 59))
        try service.log(.type2, at: date(day: 12, hour: 8, minute: 0))
        try service.log(.type3, at: date(day: 10, hour: 0, minute: 0))
        try service.log(.type4, at: date(day: 14, hour: 23, minute: 59))
        try service.log(.type5, at: date(day: 15, hour: 0, minute: 0))
        try service.log(.type6, at: date(day: 10, hour: 18, minute: 30))

        // From the start of the 10th up to, but not including, the 15th.
        let interval = DateInterval(
            start: try date(day: 10, hour: 0, minute: 0),
            end: try date(day: 15, hour: 0, minute: 0)
        )
        let entries = try service.entries(in: interval)

        #expect(entries.map(\.stoolType) == [.type3, .type6, .type2, .type4])
        #expect(entries.map(\.date) == entries.map(\.date).sorted())

        let empty = DateInterval(start: try date(day: 20, hour: 0, minute: 0), end: try date(day: 27, hour: 0, minute: 0))
        #expect(try service.entries(in: empty).isEmpty)
    }

    @Test func hasEntriesIsFalseOnAnEmptyStoreAndTrueAfterOneEntry() throws {
        let (service, container) = try makeService()
        defer { withExtendedLifetime(container) {} }

        #expect(try service.hasEntries() == false)

        try service.log(.type4, at: Date(timeIntervalSince1970: 1_800_000_000))

        #expect(try service.hasEntries() == true)
    }
}
