import Foundation
import SwiftData

/// Opens the store that holds the entries.
///
/// A store that fails to open is never deleted or replaced: the error is
/// thrown and the files stay where they are.
nonisolated enum AppStore {

    /// The container for this launch: the on-disk store, or an in-memory
    /// store when a fixture launch argument is set.
    static func makeContainer(for environment: AppEnvironment, now: Date = .now) throws -> ModelContainer {
        switch environment.fixtureMode {
        case .none:
            return try makeContainer(at: ModelConfiguration().url)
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

    /// An on-disk store at the given URL.
    static func makeContainer(at url: URL) throws -> ModelContainer {
        let schema = Schema(versionedSchema: KakokiteSchemaV1.self)
        let configuration = ModelConfiguration(schema: schema, url: url)
        return try ModelContainer(
            for: schema,
            migrationPlan: KakokiteMigrationPlan.self,
            configurations: [configuration]
        )
    }

    private static func makeInMemoryContainer() throws -> ModelContainer {
        let schema = Schema(versionedSchema: KakokiteSchemaV1.self)
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
        return try ModelContainer(
            for: schema,
            migrationPlan: KakokiteMigrationPlan.self,
            configurations: [configuration]
        )
    }
}
