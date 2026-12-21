import Foundation
import Observation
import SwiftData

/// Why sync couldn't be turned on.
nonisolated enum SyncError: Error, Equatable {
    /// This iPhone isn't signed in to iCloud.
    case noAccount
}

/// Owns the store the app is showing, and switches between the device store
/// and the iCloud store when the user turns sync on or off.
///
/// Switching merges the entries of the store being left into the one being
/// opened. Nothing is ever deleted: not an entry, not a store file, and
/// nothing in iCloud. If a step fails, the choice and the container stay as
/// they were and the error is thrown.
@MainActor @Observable final class SyncController {
    typealias StoreFactory = (StoreKind) throws -> ModelContainer

    /// The container the screens use.
    private(set) var container: ModelContainer
    /// The stored choice; nil when the user has not been asked yet.
    private(set) var choice: SyncChoice?
    /// Whether this iPhone is signed in to iCloud, as of the last refresh.
    private(set) var accountAvailable: Bool

    private let choiceStore: any SyncChoiceStore
    private let account: any CloudAccount
    private let makeStore: StoreFactory
    /// The stores opened so far. Each is opened once and kept, so the same
    /// file is never open in two containers.
    private var openStores: [StoreKind: ModelContainer] = [:]

    /// Opens the store for the stored choice: the iCloud store when it is
    /// `.iCloud`, otherwise the device store. Throws if it can't be opened.
    ///
    /// `accountAvailable` starts as given and is corrected by the first
    /// `refreshAccount()`.
    init(
        choiceStore: any SyncChoiceStore,
        account: any CloudAccount,
        accountAvailable: Bool = true,
        makeStore: @escaping StoreFactory
    ) throws {
        self.choiceStore = choiceStore
        self.account = account
        self.makeStore = makeStore
        self.accountAvailable = accountAvailable
        let choice = choiceStore.load()
        let kind: StoreKind = choice == .iCloud ? .iCloud : .device
        let container = try makeStore(kind)
        self.choice = choice
        self.container = container
        self.openStores[kind] = container
    }

    /// Asks again whether this iPhone is signed in to iCloud.
    func refreshAccount() async {
        accountAvailable = await account.isAvailable()
    }

    /// Keeps the entries on this iPhone only. The store doesn't change.
    func chooseDeviceOnly() {
        choiceStore.save(.deviceOnly)
        choice = .deviceOnly
    }

    /// Opens the iCloud store, copies this iPhone's entries into it and
    /// shows it. The device store is left as it is. Throws
    /// `SyncError.noAccount`, and changes nothing, when this iPhone isn't
    /// signed in to iCloud.
    func turnOnSync() async throws {
        await refreshAccount()
        guard accountAvailable else { throw SyncError.noAccount }
        guard choice != .iCloud else { return }
        try switchStore(to: .iCloud, storing: .iCloud)
    }

    /// Opens the device store, copies the iCloud store's entries into it
    /// and shows it. Nothing is deleted from iCloud.
    func turnOffSync() throws {
        guard choice == .iCloud else {
            chooseDeviceOnly()
            return
        }
        try switchStore(to: .device, storing: .deviceOnly)
    }

    private func switchStore(to kind: StoreKind, storing newChoice: SyncChoice) throws {
        let target = try store(kind)
        try EntryMerge.merge(from: container.mainContext, into: target.mainContext)
        choiceStore.save(newChoice)
        choice = newChoice
        container = target
    }

    private func store(_ kind: StoreKind) throws -> ModelContainer {
        if let open = openStores[kind] {
            return open
        }
        let opened = try makeStore(kind)
        openStores[kind] = opened
        return opened
    }
}

extension AppEnvironment {
    /// The sync controller for this launch. With a fixture argument (Debug
    /// only) everything is fake and in memory: no store file, no real
    /// preference and no iCloud. Otherwise the two on-disk stores, the
    /// stored choice and the iPhone's iCloud account.
    @MainActor func makeSyncController(now: Date = .now) throws -> SyncController {
        #if DEBUG
        if usesFakeData {
            let device = try AppStore.makeContainer(for: self, now: now)
            let cloud = try AppStore.makeContainer(for: AppEnvironment(arguments: ["-FixtureEmpty"]))
            // With sync already on, the entries are in the iCloud store.
            // Without an account they are not: the system removes the local
            // copy of the iCloud store until the iPhone signs in again.
            if fixtureSyncChoice == .iCloud && fixtureAccountAvailable {
                try EntryMerge.merge(from: device.mainContext, into: cloud.mainContext)
            }
            return try SyncController(
                choiceStore: InMemorySyncChoiceStore(fixtureSyncChoice),
                account: FixedCloudAccount(available: fixtureAccountAvailable),
                accountAvailable: fixtureAccountAvailable
            ) { kind in
                kind == .iCloud ? cloud : device
            }
        }
        #endif
        // A choice of iCloud without this build's iCloud store file (first
        // launch of a build that names the file differently, for one) is
        // forgotten: the device store opens and S7 asks again.
        let choiceStore = UserDefaultsSyncChoiceStore()
        SyncChoice.resolve(
            choiceStore,
            syncedStoreExists: FileManager.default.fileExists(atPath: AppStore.syncedStoreURL.path)
        )
        return try SyncController(
            choiceStore: choiceStore,
            account: CloudKitAccount(),
            makeStore: { try AppStore.makeContainer($0) }
        )
    }
}
