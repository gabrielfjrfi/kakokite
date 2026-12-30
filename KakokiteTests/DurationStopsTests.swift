import Testing
@testable import Kakokite

@Suite(.simulatorOnly) struct DurationStopsTests {

    @Test func firstStopIsNotSet() {
        let stops = DurationStops(existing: nil)
        #expect(stops.minutes(at: 0) == nil)
        #expect(stops.index(of: nil) == 0)
        #expect(stops.count == 11)
    }

    @Test func everyStandardChoiceMapsBothWays() {
        let stops = DurationStops(existing: nil)
        let expected = [1, 2, 3, 5, 10, 15, 20, 30, 45, 60]
        #expect((1..<stops.count).map { stops.minutes(at: $0) } == expected)
        for (offset, minutes) in expected.enumerated() {
            #expect(stops.index(of: minutes) == offset + 1)
        }
    }

    @Test(arguments: [(12, 6), (4, 4), (90, 11)])
    func anotherExistingValueIsInsertedInOrder(minutes: Int, index: Int) {
        let stops = DurationStops(existing: minutes)
        #expect(stops.count == 12)
        #expect(stops.minutes(at: index) == minutes)
        #expect(stops.index(of: minutes) == index)
        let durations = (1..<stops.count).compactMap { stops.minutes(at: $0) }
        #expect(durations.count == 11)
        #expect(durations == durations.sorted())
        #expect(stops.index(of: nil) == 0)
    }

    @Test func standardExistingValueAddsNoStop() {
        #expect(DurationStops(existing: 10) == DurationStops(existing: nil))
    }

    @Test func unknownIndexIsNil() {
        let stops = DurationStops(existing: nil)
        #expect(stops.minutes(at: -1) == nil)
        #expect(stops.minutes(at: stops.count) == nil)
    }
}
