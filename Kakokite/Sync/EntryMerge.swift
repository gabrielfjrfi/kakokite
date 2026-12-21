import Foundation
import SwiftData

/// Copies entries from one store into another when sync is turned on or
/// off.
@MainActor enum EntryMerge {

    /// Writes every entry of `source` into `destination`, matched by `id`:
    /// an entry that is already there gets the source's date, type and
    /// details, and one that is not is inserted. Nothing is ever deleted
    /// from either side, and `source` is not changed.
    ///
    /// Saves `destination` once at the end; a failed save is rolled back
    /// and thrown. Returns how many entries were inserted.
    @discardableResult
    static func merge(from source: ModelContext, into destination: ModelContext) throws -> Int {
        let sourceEntries = try source.fetch(FetchDescriptor<Entry>())
        // Ids are not unique in the store, so one id can have several
        // entries: all of them get the source's values.
        var existing = Dictionary(grouping: try destination.fetch(FetchDescriptor<Entry>()), by: \.id)
        var inserted = 0

        for entry in sourceEntries {
            if let matches = existing[entry.id] {
                for match in matches {
                    copyValues(from: entry, to: match)
                }
            } else {
                let copy = Entry(id: entry.id, date: entry.date, stoolType: entry.stoolType)
                copyValues(from: entry, to: copy)
                destination.insert(copy)
                existing[entry.id] = [copy]
                inserted += 1
            }
        }

        do {
            try destination.save()
        } catch {
            destination.rollback()
            throw error
        }
        return inserted
    }

    /// The stored values as they are, so nothing is lost on the way.
    private static func copyValues(from source: Entry, to target: Entry) {
        target.date = source.date
        target.stoolTypeRaw = source.stoolTypeRaw
        target.urgencyRaw = source.urgencyRaw
        target.painRaw = source.painRaw
        target.blood = source.blood
        target.colourRaw = source.colourRaw
        target.sizeRaw = source.sizeRaw
        target.durationMinutes = source.durationMinutes
        target.note = source.note
    }
}
