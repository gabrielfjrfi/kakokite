import Foundation
import Testing
@testable import Kakokite

@Suite(.simulatorOnly) struct SyncChoiceTests {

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

    @Test func resolveClearsICloudChoiceWithoutStore() throws {
        try withDefaults { defaults in
            let store = UserDefaultsSyncChoiceStore(defaults: defaults)
            store.save(.iCloud)
            SyncChoice.resolve(store, syncedStoreExists: false)
            #expect(store.load() == nil)
            #expect(defaults.object(forKey: SyncChoice.storageKey) == nil)
        }

        let memory = InMemorySyncChoiceStore(.iCloud)
        SyncChoice.resolve(memory, syncedStoreExists: false)
        #expect(memory.load() == nil)
    }

    @Test func resolveKeepsICloudChoiceWithStore() throws {
        try withDefaults { defaults in
            let store = UserDefaultsSyncChoiceStore(defaults: defaults)
            store.save(.iCloud)
            SyncChoice.resolve(store, syncedStoreExists: true)
            #expect(store.load() == .iCloud)
        }

        let memory = InMemorySyncChoiceStore(.iCloud)
        SyncChoice.resolve(memory, syncedStoreExists: true)
        #expect(memory.load() == .iCloud)
    }

    @Test func resolveKeepsDeviceOnlyAndUnasked() throws {
        for syncedStoreExists in [false, true] {
            try withDefaults { defaults in
                let store = UserDefaultsSyncChoiceStore(defaults: defaults)
                SyncChoice.resolve(store, syncedStoreExists: syncedStoreExists)
                #expect(store.load() == nil)

                store.save(.deviceOnly)
                SyncChoice.resolve(store, syncedStoreExists: syncedStoreExists)
                #expect(store.load() == .deviceOnly)
            }

            let unasked = InMemorySyncChoiceStore()
            SyncChoice.resolve(unasked, syncedStoreExists: syncedStoreExists)
            #expect(unasked.load() == nil)

            let deviceOnly = InMemorySyncChoiceStore(.deviceOnly)
            SyncChoice.resolve(deviceOnly, syncedStoreExists: syncedStoreExists)
            #expect(deviceOnly.load() == .deviceOnly)
        }
    }

    @Test func clearedChoiceReadsAsNotAsked() throws {
        try withDefaults { defaults in
            let store = UserDefaultsSyncChoiceStore(defaults: defaults)
            store.save(.iCloud)
            store.clear()
            #expect(store.load() == nil)
            #expect(defaults.object(forKey: SyncChoice.storageKey) == nil)

            store.clear()
            #expect(store.load() == nil)

            store.save(.deviceOnly)
            #expect(store.load() == .deviceOnly)
        }

        let memory = InMemorySyncChoiceStore(.deviceOnly)
        memory.clear()
        #expect(memory.load() == nil)
    }
}
