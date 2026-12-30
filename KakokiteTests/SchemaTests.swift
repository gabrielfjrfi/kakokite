import SwiftData
import Testing
@testable import Kakokite

@Suite(.simulatorOnly) struct SchemaTests {

    @Test func schemaVersionIsTwo() {
        #expect(KakokiteSchemaV1.versionIdentifier == Schema.Version(1, 0, 0))
        #expect(KakokiteSchemaV2.versionIdentifier == Schema.Version(2, 0, 0))
        #expect(KakokiteMigrationPlan.schemas.map { ObjectIdentifier($0) } == [
            ObjectIdentifier(KakokiteSchemaV1.self),
            ObjectIdentifier(KakokiteSchemaV2.self),
        ])
        #expect(KakokiteMigrationPlan.stages.count == 1)
    }
}
