#if DEBUG
import CoreData
import os
import SwiftData

/// Creates the CloudKit development schema for `Entry`. Debug only, and
/// only with the `-InitCloudKitSchema` launch argument and no fixture
/// argument. It needs a device or simulator that is signed in to iCloud.
///
/// This is Apple's recipe from "Syncing model data across a person's
/// devices": Core Data with CloudKit opens the iCloud store, creates the
/// record types, and closes the store again before SwiftData opens it. The
/// device store is never touched.
nonisolated enum CloudSchemaSetup {
    static let argument = "-InitCloudKitSchema"

    private enum SetupError: Error {
        case noModel
    }

    /// Call before the UI loads, and before any store is opened.
    static func runIfRequested(arguments: [String], environment: AppEnvironment) {
        guard arguments.contains(argument), !environment.usesFakeData else { return }
        let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "Kakokite", category: "CloudSchemaSetup")
        do {
            // The pool makes sure the Core Data container is gone before
            // SwiftData opens the same file.
            try autoreleasepool {
                let description = NSPersistentStoreDescription(url: AppStore.syncedStoreURL)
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
