import Foundation
import Testing
import UIKit
@testable import Kakokite

@Suite(.simulatorOnly) struct StoolTypeTests {

    @Test func rawValuesAreOneToSeven() {
        #expect(StoolType.allCases.map(\.rawValue) == [1, 2, 3, 4, 5, 6, 7])
    }

    @Test func outOfRangeRawValueFallsBack() {
        let entry = Entry(date: Date(timeIntervalSince1970: 1_800_000_000), stoolType: .type1)
        entry.stoolTypeRaw = 99
        #expect(entry.stoolType == .type4)
    }

    @Test func everyTypeHasAnImage() {
        for type in StoolType.allCases {
            #expect(UIImage(named: type.imageName) != nil, "No image named \(type.imageName)")
        }
    }
}
