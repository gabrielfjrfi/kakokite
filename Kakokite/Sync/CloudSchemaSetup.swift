#if DEBUG
import CoreData
import os
import SwiftData

/// Creates the CloudKit development schema for `Entry`. Debug only, and
/// only with the `-InitCloudKitSchema` launch argument and no fixture
/// argument. It needs a device or simulator that is signed in to iCloud.
///
/// This is Apple's recipe from "Syncing model data across a person's
/// devices": Core Data with CloudKit opens a store, creates the record
/// types, and closes the store again. The step uses a throwaway store in a
/// new temporary folder, which it deletes afterwards, and never opens the
/// app's stores.
nonisolated enum CloudSchemaSetup {
    static let argument = "-InitCloudKitSchema"

    private enum SetupError: Error {
        case noModel
    }

    /// Call before the UI loads, and before any store is opened.
    static func runIfRequested(arguments: [String], environment: AppEnvironment) {
        guard arguments.contains(argument), !environment.usesFakeData else { return }
        let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "Kakokite", category: "CloudSchemaSetup")
        // A new folder each run, so nothing the app uses is in it.
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("CloudSchemaSetup-\(UUID().uuidString)", isDirectory: true)
        // Only this folder is ever deleted, whether the setup works or not.
        defer { try? FileManager.default.removeItem(at: folder) }
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            // The pool makes sure the Core Data container is gone before
            // the folder is deleted and SwiftData opens the app's stores.
            try autoreleasepool {
                let description = NSPersistentStoreDescription(
                    url: folder.appendingPathComponent("CloudSchemaSetup.store")
                )
                description.cloudKitContainerOptions = NSPersistentCloudKitContainerOptions(
                    containerIdentifier: AppStore.cloudContainerIdentifier
                )
                // Loaded synchronously, so it is done before the schema is
                // initialized.
                description.shouldAddStoreAsynchronously = false
                guard let model = NSManagedObjectModel.makeManagedObjectModel(for: [Entry.self]) else {
                    throw SetupError.noModel
                }
                let container = NSPersistentCloudKitContainer(name: "Synced", managedObjectModel: model)
                container.persistentStoreDescriptions = [description]
                nonisolated(unsafe) var loadError: (any Error)?
                container.loadPersistentStores { _, error in
                    loadError = error
                }
                if let loadError {
                    throw loadError
                }
                try container.initializeCloudKitSchema()
                if let store = container.persistentStoreCoordinator.persistentStores.first {
                    try container.persistentStoreCoordinator.remove(store)
                }
            }
            logger.notice("CloudKit development schema: succeeded")
        } catch {
            logger.error("CloudKit development schema: failed")
        }
    }
}
#endif
