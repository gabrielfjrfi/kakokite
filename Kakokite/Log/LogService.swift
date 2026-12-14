import Foundation
import SwiftData

/// Why a change to the log was refused.
nonisolated enum LogError: Error, Equatable {
    /// The entry's time would be later than now.
    case dateInFuture
}

/// Records movements, removes them again, and reads entries back.
@MainActor struct LogService {
    let context: ModelContext

    /// Inserts one entry of the given type and saves.
    @discardableResult func log(_ type: StoolType, at date: Date = .now) throws -> Entry {
        let entry = Entry(date: date, stoolType: type)
        context.insert(entry)
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        return entry
    }

    /// Inserts an entry with the draft's values and saves: a movement that
    /// wasn't logged at the time. A date later than `now` is refused with
    /// `LogError.dateInFuture`, and nothing is added.
    @discardableResult func add(_ draft: EntryDraft, now: Date = .now) throws -> Entry {
        guard draft.date <= now else { throw LogError.dateInFuture }
        let entry = Entry(date: draft.date, stoolType: draft.stoolType)
        draft.apply(to: entry)
        context.insert(entry)
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        return entry
    }

    /// Writes the draft to the entry and saves. A date later than `now` is
    /// refused with `LogError.dateInFuture`, and nothing changes.
    func update(_ entry: Entry, with draft: EntryDraft, now: Date = .now) throws {
        guard draft.date <= now else { throw LogError.dateInFuture }
        draft.apply(to: entry)
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    /// Deletes that entry and saves.
    func undo(_ entry: Entry) throws {
        context.delete(entry)
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    /// The entries on the calendar day that contains `date`, newest first.
    func entries(onDayOf date: Date, calendar: Calendar = .current) throws -> [Entry] {
        let start = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return [] }
        let descriptor = FetchDescriptor<Entry>(
            predicate: #Predicate { $0.date >= start && $0.date < end },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        return try context.fetch(descriptor)
    }

    /// The entries from the interval's start up to, but not including, its
    /// end, oldest first.
    func entries(in interval: DateInterval) throws -> [Entry] {
        let start = interval.start
        let end = interval.end
        let descriptor = FetchDescriptor<Entry>(
            predicate: #Predicate { $0.date >= start && $0.date < end },
            sortBy: [SortDescriptor(\.date)]
        )
        return try context.fetch(descriptor)
    }

    /// Whether anything has ever been logged: a count of at most one.
    func hasEntries() throws -> Bool {
        var descriptor = FetchDescriptor<Entry>()
        descriptor.fetchLimit = 1
        return try context.fetchCount(descriptor) > 0
    }

    /// Every entry, newest first.
    func allEntries() throws -> [Entry] {
        try context.fetch(FetchDescriptor<Entry>(sortBy: [SortDescriptor(\.date, order: .reverse)]))
    }
}
