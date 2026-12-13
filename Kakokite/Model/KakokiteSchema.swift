import Foundation
import SwiftData

/// Version 1 of the stored data: one model, `Entry`.
nonisolated enum KakokiteSchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] { [Entry.self] }

    /// One bowel movement.
    @Model final class Entry {
        @Attribute(.unique) var id: UUID
        /// When it happened.
        var date: Date
        /// 1 to 7; read it through `stoolType`.
        var stoolTypeRaw: Int

        // Optional details, unused until the entry sheet exists (M2). They
        // are in the first schema version so that M2 needs no migration.
        var urgencyRaw: String?
        var painRaw: String?
        var blood: Bool?
        var colourRaw: String?
        var sizeRaw: String?
        var durationMinutes: Int?
        var note: String?

        init(id: UUID = UUID(), date: Date, stoolType: StoolType) {
            self.id = id
            self.date = date
            self.stoolTypeRaw = stoolType.rawValue
            self.urgencyRaw = nil
            self.painRaw = nil
            self.blood = nil
            self.colourRaw = nil
            self.sizeRaw = nil
            self.durationMinutes = nil
            self.note = nil
        }

        /// The stored type, or type 4 if the stored value is out of range.
        var stoolType: StoolType { StoolType(rawValue: stoolTypeRaw) ?? .type4 }
    }
}

/// How the stored data moves from one schema version to the next. There is
/// only one version so far, so there are no stages.
nonisolated enum KakokiteMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [KakokiteSchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

typealias Entry = KakokiteSchemaV1.Entry
