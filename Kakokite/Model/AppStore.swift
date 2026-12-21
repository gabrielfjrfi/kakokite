import Foundation
import SwiftData

/// Which of the two on-disk stores.
nonisolated enum StoreKind: String, Sendable {
    /// Kept on this iPhone only. Never synced.
    case device
    /// Mirrored to the private database of the user's own iCloud.
    case iCloud
}

/// Opens the stores that hold the entries.
///
/// A store that fails to open is never deleted or replaced: the error is
/// thrown and the files stay where they are.
nonisolated enum AppStore {

    /// The CloudKit container the iCloud store is mirrored to.
    static let cloudContainerIdentifier = "iCloud.com.gabrielfernandez.kakokite"

    /// Where the device store is: the default SwiftData location.
    static var deviceStoreURL: URL { ModelConfiguration().url }

    /// Where the iCloud store is: `Synced.store`, beside the device store.
    static var syncedStoreURL: URL {
        deviceStoreURL.deletingLastPathComponent().appending(path: "Synced.store")
    }

    /// The container for this launch: an in-memory store when a fixture
    /// launch argument is set; otherwise the iCloud store when the stored
    /// sync choice is `.iCloud`, and the device store when it is not.
    static func makeContainer(for environment: AppEnvironment, now: Date = .now) throws -> ModelContainer {
        switch environment.fixtureMode {
        case .none:
            let choice = UserDefaultsSyncChoiceStore().load()
            return try makeContainer(choice == .iCloud ? .iCloud : .device)
        case .empty:
            return try makeInMemoryContainer()
        case .data:
            let container = try makeInMemoryContainer()
            #if DEBUG
            let context = ModelContext(container)
            for entry in FixtureData.entries(now: now) {
                context.insert(entry)
            }
            try context.save()
            #endif
            return container
        }
    }

    /// One of the two on-disk stores.
    static func makeContainer(_ kind: StoreKind) throws -> ModelContainer {
        switch kind {
        case .device:
            return try makeContainer(at: deviceStoreURL)
        case .iCloud:
            return try makeContainer(
                at: syncedStoreURL,
                cloudKitDatabase: .private(cloudContainerIdentifier)
            )
        }
    }

    /// An on-disk store at the given URL, never synced.
    static func makeContainer(at url: URL) throws -> ModelContainer {
        try makeContainer(at: url, cloudKitDatabase: .none)
    }

    /// The CloudKit database is always given. With the iCloud entitlement
    /// the default is `.automatic`, which would sync a store without the
    /// user asking.
    private static func makeContainer(
        at url: URL,
        cloudKitDatabase: ModelConfiguration.CloudKitDatabase
    ) throws -> ModelContainer {
        let schema = Schema(versionedSchema: KakokiteSchemaV2.self)
        let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: cloudKitDatabase)
        return try ModelContainer(
            for: schema,
            migrationPlan: KakokiteMigrationPlan.self,
            configurations: [configuration]
        )
    }

    private static func makeInMemoryContainer() throws -> ModelContainer {
        let schema = Schema(versionedSchema: KakokiteSchemaV2.self)
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: true,
            cloudKitDatabase: .none
        )
        return try ModelContainer(
            for: schema,
            migrationPlan: KakokiteMigrationPlan.self,
            configurations: [configuration]
        )
    }
}
