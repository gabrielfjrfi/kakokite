import Foundation
import SwiftData
import Testing
@testable import Kakokite

@Suite(.simulatorOnly) @MainActor struct EntryMergeTests {

    private func makeContainer() throws -> ModelContainer {
        try AppStore.makeContainer(for: AppEnvironment(arguments: ["Kakokite", "-FixtureEmpty"]))
    }

    /// An entry with every detail set.
    @discardableResult
    private func insertFullEntry(id: UUID = UUID(), into context: ModelContext) throws -> Entry {
        let entry = Entry(id: id, date: Date(timeIntervalSince1970: 1_800_000_000), stoolType: .type6)
        entry.urgency = .severe
        entry.pain = .mild
        entry.blood = true
        entry.colour = .yellow
        entry.size = .small
        entry.durationMinutes = 7
        entry.note = "A note"
        context.insert(entry)
        try context.save()
        return entry
    }

    private func entries(in container: ModelContainer) throws -> [Entry] {
        try container.mainContext.fetch(FetchDescriptor<Entry>(sortBy: [SortDescriptor(\.date)]))
    }

    @Test func insertsMissingEntries() throws {
        let source = try makeContainer()
        let destination = try makeContainer()
        let full = try insertFullEntry(into: source.mainContext)
        let plain = Entry(date: Date(timeIntervalSince1970: 1_800_000_600), stoolType: .type2)
        source.mainContext.insert(plain)
        try source.mainContext.save()

        let inserted = try EntryMerge.merge(from: source.mainContext, into: destination.mainContext)

        #expect(inserted == 2)
        let merged = try entries(in: destination)
        #expect(merged.count == 2)
        let first = try #require(merged.first)
        #expect(first.id == full.id)
        #expect(first.date == full.date)
        #expect(first.stoolType == .type6)
        #expect(first.urgency == .severe)
        #expect(first.pain == .mild)
        #expect(first.blood == true)
        #expect(first.colour == .yellow)
        #expect(first.size == .small)
        #expect(first.durationMinutes == 7)
        #expect(first.note == "A note")
        let second = try #require(merged.last)
        #expect(second.id == plain.id)
        #expect(second.date == plain.date)
        #expect(second.stoolType == .type2)
        #expect(second.urgencyRaw == nil)
        #expect(second.painRaw == nil)
        #expect(second.blood == nil)
        #expect(second.colourRaw == nil)
        #expect(second.sizeRaw == nil)
        #expect(second.durationMinutes == nil)
        #expect(second.note == nil)
    }

    @Test func overwritesEntryWithSameId() throws {
        let source = try makeContainer()
        let destination = try makeContainer()
        let full = try insertFullEntry(into: source.mainContext)
        let old = Entry(id: full.id, date: Date(timeIntervalSince1970: 1_700_000_000), stoolType: .type1)
        old.note = "Old note"
        old.sizeRaw = StoolSize.large.rawValue
        destination.mainContext.insert(old)
        try destination.mainContext.save()

        let inserted = try EntryMerge.merge(from: source.mainContext, into: destination.mainContext)

        #expect(inserted == 0)
        let merged = try entries(in: destination)
        #expect(merged.count == 1)
        let entry = try #require(merged.first)
        #expect(entry.id == full.id)
        #expect(entry.date == full.date)
        #expect(entry.stoolType == .type6)
        #expect(entry.urgency == .severe)
        #expect(entry.pain == .mild)
        #expect(entry.blood == true)
        #expect(entry.colour == .yellow)
        #expect(entry.size == .small)
        #expect(entry.durationMinutes == 7)
        #expect(entry.note == "A note")
    }

    @Test func neverDeletesFromDestination() throws {
        let source = try makeContainer()
        let destination = try makeContainer()
        try insertFullEntry(into: source.mainContext)
        let onlyThere = Entry(date: Date(timeIntervalSince1970: 1_700_000_000), stoolType: .type3)
        onlyThere.note = "Only in the destination"
        destination.mainContext.insert(onlyThere)
        try destination.mainContext.save()

        let inserted = try EntryMerge.merge(from: source.mainContext, into: destination.mainContext)

        #expect(inserted == 1)
        let merged = try entries(in: destination)
        #expect(merged.count == 2)
        let kept = try #require(merged.first { $0.id == onlyThere.id })
        #expect(kept.stoolType == .type3)
        #expect(kept.note == "Only in the destination")
    }

    @Test func leavesSourceUnchanged() throws {
        let source = try makeContainer()
        let destination = try makeContainer()
        let full = try insertFullEntry(into: source.mainContext)
        let other = Entry(date: Date(timeIntervalSince1970: 1_700_000_000), stoolType: .type3)
        destination.mainContext.insert(other)
        try destination.mainContext.save()

        try EntryMerge.merge(from: source.mainContext, into: destination.mainContext)

        #expect(source.mainContext.hasChanges == false)
        let remaining = try entries(in: source)
        #expect(remaining.count == 1)
        let entry = try #require(remaining.first)
        #expect(entry.id == full.id)
        #expect(entry.date == Date(timeIntervalSince1970: 1_800_000_000))
        #expect(entry.stoolType == .type6)
        #expect(entry.note == "A note")
    }

    @Test func mergingTwiceAddsNothing() throws {
        let source = try makeContainer()
        let destination = try makeContainer()
        try insertFullEntry(into: source.mainContext)
        source.mainContext.insert(Entry(date: Date(timeIntervalSince1970: 1_800_000_600), stoolType: .type2))
        try source.mainContext.save()

        let first = try EntryMerge.merge(from: source.mainContext, into: destination.mainContext)
        let second = try EntryMerge.merge(from: source.mainContext, into: destination.mainContext)

        #expect(first == 2)
        #expect(second == 0)
        #expect(try entries(in: destination).count == 2)
    }
}
