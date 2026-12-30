import Foundation
import SwiftData
import Testing
@testable import Kakokite

@Suite(.simulatorOnly) @MainActor struct SchemaMigrationTests {

    /// What one entry holds, whatever the schema version.
    private struct Values: Equatable {
        var id: UUID
        var date: Date
        var stoolTypeRaw: Int
        var urgencyRaw: String?
        var painRaw: String?
        var blood: Bool?
        var colourRaw: String?
        var sizeRaw: String?
        var durationMinutes: Int?
        var note: String?
    }

    @Test func v1StoreOpensAsV2() throws {
        let folder = FileManager.default.temporaryDirectory
            .appending(path: "SchemaMigrationTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "Test.store")

        let expected = [
            // Every detail set.
            Values(
                id: UUID(),
                date: Date(timeIntervalSince1970: 1_800_000_000),
                stoolTypeRaw: 1,
                urgencyRaw: Severity.severe.rawValue,
                painRaw: Severity.mild.rawValue,
                blood: true,
                colourRaw: StoolColour.darkBrown.rawValue,
                sizeRaw: StoolSize.large.rawValue,
                durationMinutes: 12,
                note: "After a late dinner"
            ),
            // No detail set.
            Values(id: UUID(), date: Date(timeIntervalSince1970: 1_800_086_400), stoolTypeRaw: 4),
            Values(
                id: UUID(),
                date: Date(timeIntervalSince1970: 1_800_172_800),
                stoolTypeRaw: 7,
                blood: false,
                durationMinutes: 2
            ),
        ]

        // Written with version 1 only, then closed.
        do {
            let schema = Schema(versionedSchema: KakokiteSchemaV1.self)
            let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
            let container = try ModelContainer(for: schema, configurations: [configuration])
            let context = ModelContext(container)
            for values in expected {
                let type = try #require(StoolType(rawValue: values.stoolTypeRaw))
                let entry = KakokiteSchemaV1.Entry(id: values.id, date: values.date, stoolType: type)
                entry.urgencyRaw = values.urgencyRaw
                entry.painRaw = values.painRaw
                entry.blood = values.blood
                entry.colourRaw = values.colourRaw
                entry.sizeRaw = values.sizeRaw
                entry.durationMinutes = values.durationMinutes
                entry.note = values.note
                context.insert(entry)
            }
            try context.save()
        }

        let container = try AppStore.makeContainer(at: url)
        let entries = try container.mainContext.fetch(FetchDescriptor<Entry>(sortBy: [SortDescriptor(\.date)]))
        let found = entries.map {
            Values(
                id: $0.id,
                date: $0.date,
                stoolTypeRaw: $0.stoolTypeRaw,
                urgencyRaw: $0.urgencyRaw,
                painRaw: $0.painRaw,
                blood: $0.blood,
                colourRaw: $0.colourRaw,
                sizeRaw: $0.sizeRaw,
                durationMinutes: $0.durationMinutes,
                note: $0.note
            )
        }
        #expect(found == expected)
    }

    @Test func duplicateIdsAreAllowedInV2() throws {
        let container = try AppStore.makeContainer(for: AppEnvironment(arguments: ["Kakokite", "-FixtureEmpty"]))
        let context = container.mainContext
        let id = UUID()
        context.insert(Entry(id: id, date: Date(timeIntervalSince1970: 1_800_000_000), stoolType: .type3))
        context.insert(Entry(id: id, date: Date(timeIntervalSince1970: 1_800_000_600), stoolType: .type5))
        try context.save()

        let entries = try ModelContext(container).fetch(FetchDescriptor<Entry>())
        #expect(entries.count == 2)
        #expect(entries.allSatisfy { $0.id == id })
    }
}
