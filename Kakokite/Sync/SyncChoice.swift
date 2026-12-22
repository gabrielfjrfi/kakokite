import Foundation
import Synchronization

/// Where the user chose to keep their entries. The raw values are stored
/// and never change.
nonisolated enum SyncChoice: String, Sendable {
    /// On this iPhone only.
    case deviceOnly
    /// In the user's own iCloud.
    case iCloud

    /// The UserDefaults key the choice is stored under.
    static let storageKey = "syncChoice"

    /// The stored choice; nil, for not asked yet, when nothing is stored or
    /// the stored value is unknown.
    init?(storedValue: String?) {
        guard let storedValue, let choice = SyncChoice(rawValue: storedValue) else { return nil }
        self = choice
    }

    /// Forgets a choice of iCloud when the iCloud store file is missing, so
    /// the app opens the device store and asks the sync question again
    /// instead of showing a new, empty iCloud store. Every other
    /// combination changes nothing.
    static func resolve(_ store: any SyncChoiceStore, syncedStoreExists: Bool) {
        if store.load() == .iCloud && !syncedStoreExists {
            store.clear()
        }
    }
}

/// Reads and writes the sync choice, so that fixtures and tests never touch
/// real preferences.
nonisolated protocol SyncChoiceStore: Sendable {
    /// The stored choice; nil when the user has not been asked yet.
    func load() -> SyncChoice?
    func save(_ choice: SyncChoice)
    /// Forgets the choice. After it, `load()` returns nil.
    func clear()
}

/// The choice in UserDefaults, under `SyncChoice.storageKey`.
nonisolated struct UserDefaultsSyncChoiceStore: SyncChoiceStore {
    // UserDefaults is safe to use from any thread.
    nonisolated(unsafe) private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func load() -> SyncChoice? {
        SyncChoice(storedValue: defaults.string(forKey: SyncChoice.storageKey))
    }

    func save(_ choice: SyncChoice) {
        defaults.set(choice.rawValue, forKey: SyncChoice.storageKey)
    }

    func clear() {
        defaults.removeObject(forKey: SyncChoice.storageKey)
    }
}

/// The choice in memory only, for fixtures and tests.
nonisolated final class InMemorySyncChoiceStore: SyncChoiceStore {
    private let choice: Mutex<SyncChoice?>

    init(_ choice: SyncChoice? = nil) {
        self.choice = Mutex(choice)
    }

    func load() -> SyncChoice? {
        choice.withLock { $0 }
    }

    func save(_ choice: SyncChoice) {
        self.choice.withLock { $0 = choice }
    }

    func clear() {
        choice.withLock { $0 = nil }
    }
}
