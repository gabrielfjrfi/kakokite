import Foundation
import Testing
@testable import Kakokite

@Suite(.simulatorOnly) @MainActor struct EntryDraftTests {

    private let date = Date(timeIntervalSince1970: 1_800_000_000)

    private func emptyDraft() -> EntryDraft {
        EntryDraft(date: date, stoolType: .type4, note: "")
    }

    @Test func roundTripKeepsEveryField() {
        let source = Entry(date: date, stoolType: .type6)
        source.urgency = .moderate
        source.pain = .severe
        source.blood = true
        source.colour = .darkBrown
        source.size = .small
        source.durationMinutes = 12
        source.note = "A note"

        let draft = EntryDraft(entry: source)
        let copy = Entry(date: Date(timeIntervalSince1970: 0), stoolType: .type1)
        draft.apply(to: copy)

        #expect(copy.date == date)
        #expect(copy.stoolType == .type6)
        #expect(copy.urgencyRaw == "moderate")
        #expect(copy.painRaw == "severe")
        #expect(copy.blood == true)
        #expect(copy.colourRaw == "darkBrown")
        #expect(copy.sizeRaw == "small")
        #expect(copy.durationMinutes == 12)
        #expect(copy.note == "A note")
        #expect(EntryDraft(entry: copy) == draft)
    }

    @Test func roundTripKeepsUnsetFieldsUnset() {
        let source = Entry(date: date, stoolType: .type2)

        let draft = EntryDraft(entry: source)
        #expect(draft == EntryDraft(date: date, stoolType: .type2, note: ""))

        let copy = Entry(date: Date(timeIntervalSince1970: 0), stoolType: .type1)
        copy.urgency = .mild
        copy.blood = false
        copy.durationMinutes = 3
        copy.note = "Old"
        draft.apply(to: copy)

        #expect(copy.urgencyRaw == nil)
        #expect(copy.painRaw == nil)
        #expect(copy.blood == nil)
        #expect(copy.colourRaw == nil)
        #expect(copy.sizeRaw == nil)
        #expect(copy.durationMinutes == nil)
        #expect(copy.note == nil)
    }

    @Test func storedNoteTrimsEmptiesAndCuts() {
        var draft = emptyDraft()
        #expect(draft.storedNote == nil)

        draft.note = "  \n "
        #expect(draft.storedNote == nil)

        draft.note = "  After coffee \n"
        #expect(draft.storedNote == "After coffee")

        draft.note = String(repeating: "a", count: 600)
        #expect(draft.storedNote == String(repeating: "a", count: 500))
    }

    @Test func summaryGivesThePartsInOrder() {
        var draft = emptyDraft()
        draft.urgency = .mild
        draft.pain = .severe
        draft.blood = true
        draft.colour = .red
        draft.size = .large
        draft.durationMinutes = 5
        draft.note = "A note"

        #expect(EntryDraft.summary(of: draft).map(\.key) == [
            "Mild urgency", "Severe pain", "Blood", "%lld min", "Note",
        ])
    }

    @Test func summaryLeavesOutNoneFalseAndUnset() {
        var draft = emptyDraft()
        #expect(EntryDraft.summary(of: draft).isEmpty)
        #expect(EntryDraft.summaryLine(of: draft) == nil)

        draft.urgency = Severity.none
        draft.pain = Severity.none
        draft.blood = false
        draft.colour = .brown
        draft.size = .medium
        draft.note = "   "
        #expect(EntryDraft.summary(of: draft).isEmpty)

        draft.pain = .moderate
        #expect(EntryDraft.summary(of: draft).map(\.key) == ["Moderate pain"])
    }
}
