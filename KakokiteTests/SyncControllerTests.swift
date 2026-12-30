import Foundation
import SwiftData
import Testing
@testable import Kakokite

@Suite(.simulatorOnly) @MainActor struct SyncControllerTests {

    private struct StoreUnavailable: Error {}

    /// Two in-memory stores, a choice kept in memory and a fake account.
    private struct Setup {
        let device: ModelContainer
        let cloud: ModelContainer
        let choiceStore: InMemorySyncChoiceStore
        let controller: SyncController
    }

    private func makeSetup(
        choice: SyncChoice? = nil,
        accountAvailable: Bool = true,
        failing: StoreKind? = nil
    ) throws -> Setup {
        let empty = AppEnvironment(arguments: ["Kakokite", "-FixtureEmpty"])
        let device = try AppStore.makeContainer(for: empty)
        let cloud = try AppStore.makeContainer(for: empty)
        let choiceStore = InMemorySyncChoiceStore(choice)
        let controller = try SyncController(
            choiceStore: choiceStore,
            account: FixedCloudAccount(available: accountAvailable)
        ) { kind in
            if kind == failing {
                throw StoreUnavailable()
            }
            return kind == .iCloud ? cloud : device
        }
        return Setup(device: device, cloud: cloud, choiceStore: choiceStore, controller: controller)
    }

    @discardableResult
    private func insert(_ type: StoolType, at seconds: TimeInterval, into container: ModelContainer) throws -> Entry {
        let entry = Entry(date: Date(timeIntervalSince1970: seconds), stoolType: type)
        container.mainContext.insert(entry)
        try container.mainContext.save()
        return entry
    }

    private func ids(in container: ModelContainer) throws -> Set<UUID> {
        Set(try container.mainContext.fetch(FetchDescriptor<Entry>()).map(\.id))
    }

    @Test func turnOnMergesAndStoresChoice() async throws {
        let setup = try makeSetup()
        let onDevice = try insert(.type3, at: 1_800_000_000, into: setup.device)
        let inCloud = try insert(.type5, at: 1_800_000_600, into: setup.cloud)
        #expect(setup.controller.container === setup.device)
        #expect(setup.controller.choice == nil)

        try await setup.controller.turnOnSync()

        #expect(setup.controller.choice == .iCloud)
        #expect(setup.choiceStore.load() == .iCloud)
        #expect(setup.controller.container === setup.cloud)
        #expect(try ids(in: setup.cloud) == [onDevice.id, inCloud.id])
        // The device store is left as it is.
        #expect(try ids(in: setup.device) == [onDevice.id])
    }

    @Test func turnOnWithoutAccountThrowsAndChangesNothing() async throws {
        let setup = try makeSetup(choice: .deviceOnly, accountAvailable: false)
        let onDevice = try insert(.type3, at: 1_800_000_000, into: setup.device)

        await #expect(throws: SyncError.noAccount) {
            try await setup.controller.turnOnSync()
        }

        #expect(setup.controller.choice == .deviceOnly)
        #expect(setup.choiceStore.load() == .deviceOnly)
        #expect(setup.controller.container === setup.device)
        #expect(setup.controller.accountAvailable == false)
        #expect(try ids(in: setup.device) == [onDevice.id])
        #expect(try ids(in: setup.cloud).isEmpty)
    }

    @Test func turnOnFailureKeepsChoiceAndContainer() async throws {
        let setup = try makeSetup(failing: .iCloud)
        let onDevice = try insert(.type3, at: 1_800_000_000, into: setup.device)

        await #expect(throws: StoreUnavailable.self) {
            try await setup.controller.turnOnSync()
        }

        #expect(setup.controller.choice == nil)
        #expect(setup.choiceStore.load() == nil)
        #expect(setup.controller.container === setup.device)
        #expect(try ids(in: setup.device) == [onDevice.id])
    }

    @Test func turnOffMergesBackAndStoresChoice() throws {
        let setup = try makeSetup(choice: .iCloud)
        let onDevice = try insert(.type3, at: 1_800_000_000, into: setup.device)
        let inCloud = try insert(.type5, at: 1_800_000_600, into: setup.cloud)
        #expect(setup.controller.container === setup.cloud)

        try setup.controller.turnOffSync()

        #expect(setup.controller.choice == .deviceOnly)
        #expect(setup.choiceStore.load() == .deviceOnly)
        #expect(setup.controller.container === setup.device)
        #expect(try ids(in: setup.device) == [onDevice.id, inCloud.id])
        // Nothing is removed from the iCloud store.
        #expect(try ids(in: setup.cloud) == [inCloud.id])
    }

    @Test func chooseDeviceOnlyStoresChoice() throws {
        let setup = try makeSetup()
        let onDevice = try insert(.type3, at: 1_800_000_000, into: setup.device)

        setup.controller.chooseDeviceOnly()

        #expect(setup.controller.choice == .deviceOnly)
        #expect(setup.choiceStore.load() == .deviceOnly)
        #expect(setup.controller.container === setup.device)
        #expect(try ids(in: setup.device) == [onDevice.id])
        #expect(try ids(in: setup.cloud).isEmpty)
    }
}
