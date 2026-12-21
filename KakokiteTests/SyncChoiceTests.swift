import Foundation
import Testing
@testable import Kakokite

struct SyncChoiceTests {

    /// A UserDefaults suite of its own, so real preferences are never
    /// touched; removed again afterwards.
    private func withDefaults(_ body: (UserDefaults) throws -> Void) throws {
        let name = "SyncChoiceTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        try body(defaults)
    }

    @Test func storedValuesRoundTrip() throws {
        try withDefaults { defaults in
            let store = UserDefaultsSyncChoiceStore(defaults: defaults)
            #expect(store.load() == nil)

            store.save(.iCloud)
            #expect(store.load() == .iCloud)
            #expect(defaults.string(forKey: "syncChoice") == "iCloud")

            store.save(.deviceOnly)
            #expect(store.load() == .deviceOnly)
            #expect(defaults.string(forKey: "syncChoice") == "deviceOnly")
        }

        let memory = InMemorySyncChoiceStore()
        #expect(memory.load() == nil)
        memory.save(.iCloud)
        #expect(memory.load() == .iCloud)
        memory.save(.deviceOnly)
        #expect(memory.load() == .deviceOnly)
        #expect(InMemorySyncChoiceStore(.iCloud).load() == .iCloud)
    }

    @Test func unknownStoredStringReadsAsNotAsked() throws {
        try withDefaults { defaults in
            defaults.set("somethingElse", forKey: SyncChoice.storageKey)
            #expect(UserDefaultsSyncChoiceStore(defaults: defaults).load() == nil)
        }
        #expect(SyncChoice(storedValue: "somethingElse") == nil)
        #expect(SyncChoice(storedValue: nil) == nil)
        #expect(SyncChoice(storedValue: "deviceOnly") == .deviceOnly)
        #expect(SyncChoice(storedValue: "iCloud") == .iCloud)
    }
}
