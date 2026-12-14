import Foundation

/// What the entry sheet edits: a copy of an entry's values, so that nothing
/// is written to the store until Save.
nonisolated struct EntryDraft: Equatable, Sendable {
    var date: Date
    var stoolType: StoolType
    var urgency: Severity?
    var pain: Severity?
    var blood: Bool?
    var colour: StoolColour?
    var size: StoolSize?
    /// 1...180, nil when unset.
    var durationMinutes: Int?
    /// "" when unset.
    var note: String

    /// The longest note that is stored, in characters.
    static let noteLimit = 500
    /// The durations that can be stored, in minutes.
    static let durationRange = 1...180
    /// Sits between the parts of the details line.
    static let summarySeparator = " · "

    /// The note as stored: trimmed, nil when empty, at most 500 characters.
    var storedNote: String? {
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : String(trimmed.prefix(Self.noteLimit))
    }

    /// The parts of the details line on an entry row, in order, only for
    /// what is set: urgency and pain when not none, blood when true, the
    /// duration, and whether there is a note. Colour and size are left out.
    static func summary(of draft: EntryDraft) -> [LocalizedStringResource] {
        var parts: [LocalizedStringResource] = []
        if let part = draft.urgency?.urgencySummary {
            parts.append(part)
        }
        if let part = draft.pain?.painSummary {
            parts.append(part)
        }
        if draft.blood == true {
            parts.append("Blood")
        }
        if let minutes = draft.durationMinutes {
            parts.append("\(minutes) min")
        }
        if draft.storedNote != nil {
            parts.append("Note")
        }
        return parts
    }

    /// The details line as one string, or nil when nothing in it is set.
    static func summaryLine(of draft: EntryDraft) -> String? {
        let parts = summary(of: draft)
        guard !parts.isEmpty else { return nil }
        return parts.map { String(localized: $0) }.joined(separator: summarySeparator)
    }
}

extension EntryDraft {
    /// The entry's current values.
    @MainActor init(entry: Entry) {
        self.init(
            date: entry.date,
            stoolType: entry.stoolType,
            urgency: entry.urgency,
            pain: entry.pain,
            blood: entry.blood,
            colour: entry.colour,
            size: entry.size,
            durationMinutes: entry.durationMinutes,
            note: entry.note ?? ""
        )
    }

    /// Writes every value to the entry. Saving is the caller's job.
    @MainActor func apply(to entry: Entry) {
        entry.date = date
        entry.stoolType = stoolType
        entry.urgency = urgency
        entry.pain = pain
        entry.blood = blood
        entry.colour = colour
        entry.size = size
        entry.durationMinutes = durationMinutes.map {
            min(max($0, Self.durationRange.lowerBound), Self.durationRange.upperBound)
        }
        entry.note = storedNote
    }
}
