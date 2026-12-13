import SwiftData
import Testing
@testable import Kakokite

struct SchemaTests {

    @Test func schemaVersionIsOne() {
        #expect(KakokiteSchemaV1.versionIdentifier == Schema.Version(1, 0, 0))
        #expect(KakokiteMigrationPlan.schemas.map { ObjectIdentifier($0) } == [ObjectIdentifier(KakokiteSchemaV1.self)])
        #expect(KakokiteMigrationPlan.stages.isEmpty)
    }
}
