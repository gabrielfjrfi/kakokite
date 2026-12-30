import SwiftUI
import Testing
@testable import Kakokite

@Suite(.simulatorOnly) struct AppearanceTests {

    @Test func rawValuesAreStable() {
        #expect(Appearance.allCases.map(\.rawValue) == ["system", "light", "dark"])
    }

    @Test func colorSchemes() {
        #expect(Appearance.system.colorScheme == nil)
        #expect(Appearance.light.colorScheme == .light)
        #expect(Appearance.dark.colorScheme == .dark)
    }

    @Test func unknownStoredValueFallsBackToSystem() {
        #expect(Appearance(storedValue: nil) == .system)
        #expect(Appearance(storedValue: "") == .system)
        #expect(Appearance(storedValue: "sepia") == .system)
        #expect(Appearance(storedValue: "dark") == .dark)
    }
}
