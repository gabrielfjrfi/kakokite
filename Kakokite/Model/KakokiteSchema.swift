import Foundation
import SwiftData

/// Version 1 of the stored data: one model, `Entry`. Kept as it was, so a
/// store written by it can be migrated.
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

        // Optional details, filled in on the entry sheet; nil means not
        // set. The enumerated ones are stored as raw strings: read and
        // write them through `urgency`, `pain`, `colour` and `size`.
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
    }
}

/// Version 2 of the stored data, for CloudKit: the same `Entry`, with no
/// unique constraint on `id` and a default for every required property.
/// Nothing may rely on the store keeping ids unique.
nonisolated enum KakokiteSchemaV2: VersionedSchema {
    static let versionIdentifier = Schema.Version(2, 0, 0)

    static var models: [any PersistentModel.Type] { [Entry.self] }

    /// One bowel movement.
    @Model final class Entry {
        var id: UUID = UUID()
        /// When it happened.
        var date: Date = Date.now
        /// 1 to 7; read it through `stoolType`.
        var stoolTypeRaw: Int = 4

        // Optional details, filled in on the entry sheet; nil means not
        // set. The enumerated ones are stored as raw strings: read and
        // write them through `urgency`, `pain`, `colour` and `size`.
        var urgencyRaw: String? = nil
        var painRaw: String? = nil
        var blood: Bool? = nil
        var colourRaw: String? = nil
        var sizeRaw: String? = nil
        var durationMinutes: Int? = nil
        var note: String? = nil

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
        var stoolType: StoolType {
            get { StoolType(rawValue: stoolTypeRaw) ?? .type4 }
            set { stoolTypeRaw = newValue.rawValue }
        }

        /// The stored urgency; nil if unset or the stored value is unknown.
        var urgency: Severity? {
            get { urgencyRaw.flatMap(Severity.init(rawValue:)) }
            set { urgencyRaw = newValue?.rawValue }
        }

        /// The stored pain; nil if unset or the stored value is unknown.
        var pain: Severity? {
            get { painRaw.flatMap(Severity.init(rawValue:)) }
            set { painRaw = newValue?.rawValue }
        }

        /// The stored colour; nil if unset or the stored value is unknown.
        var colour: StoolColour? {
            get { colourRaw.flatMap(StoolColour.init(rawValue:)) }
            set { colourRaw = newValue?.rawValue }
        }

        /// The stored size; nil if unset or the stored value is unknown.
        var size: StoolSize? {
            get { sizeRaw.flatMap(StoolSize.init(rawValue:)) }
            set { sizeRaw = newValue?.rawValue }
        }
    }
}

/// How the stored data moves from one schema version to the next.
nonisolated enum KakokiteMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [KakokiteSchemaV1.self, KakokiteSchemaV2.self]
    }

    static var stages: [MigrationStage] {
        [.lightweight(fromVersion: KakokiteSchemaV1.self, toVersion: KakokiteSchemaV2.self)]
    }
}

typealias Entry = KakokiteSchemaV2.Entry
