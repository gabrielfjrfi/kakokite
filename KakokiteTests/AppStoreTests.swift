import Foundation
import Testing
@testable import Kakokite

@Suite(.simulatorOnly) struct AppStoreTests {

    @Test func syncedStoreFileNamesDiffer() {
        let debug = AppStore.syncedStoreFileName(isDebugBuild: true)
        let release = AppStore.syncedStoreFileName(isDebugBuild: false)

        #expect(debug == "iCloud-Development.store")
        #expect(release == "iCloud.store")
        #expect(debug != release)
        #expect(debug != "Synced.store")
        #expect(release != "Synced.store")
    }
}
