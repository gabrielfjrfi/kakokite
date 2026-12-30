import Foundation
import Testing
@testable import Kakokite

@Suite(.simulatorOnly) struct EntryDetailsTests {

    @Test func rawValuesAreStable() {
        #expect(Severity.allCases.map(\.rawValue) == ["none", "mild", "moderate", "severe"])
        #expect(StoolColour.allCases.map(\.rawValue) == [
            "brown", "lightBrown", "darkBrown", "yellow", "green", "black", "red", "pale",
        ])
        #expect(StoolSize.allCases.map(\.rawValue) == ["small", "medium", "large"])
    }

    @Test func accessorsReadAndWriteTheRawStrings() {
        let entry = Entry(date: Date(timeIntervalSince1970: 1_800_000_000), stoolType: .type1)

        entry.urgency = .mild
        entry.pain = Severity.none
        entry.colour = .lightBrown
        entry.size = .large
        entry.stoolType = .type6

        #expect(entry.urgencyRaw == "mild")
        #expect(entry.painRaw == "none")
        #expect(entry.colourRaw == "lightBrown")
        #expect(entry.sizeRaw == "large")
        #expect(entry.stoolTypeRaw == 6)
        #expect(entry.urgency == .mild)
        #expect(entry.pain == Severity.none)
        #expect(entry.colour == .lightBrown)
        #expect(entry.size == .large)

        entry.urgency = nil
        #expect(entry.urgencyRaw == nil)
    }

    @Test func unknownStoredStringReadsAsNil() {
        let entry = Entry(date: Date(timeIntervalSince1970: 1_800_000_000), stoolType: .type1)
        entry.urgencyRaw = "extreme"
        entry.painRaw = "Mild"
        entry.colourRaw = "purple"
        entry.sizeRaw = ""

        #expect(entry.urgency == nil)
        #expect(entry.pain == nil)
        #expect(entry.colour == nil)
        #expect(entry.size == nil)
    }
}
