import CloudKit

/// Whether this iPhone is signed in to an iCloud account the app can use.
nonisolated protocol CloudAccount: Sendable {
    func isAvailable() async -> Bool
}

/// The iPhone's own iCloud account, asked through CloudKit. Any error and
/// any status other than available reads as not available.
///
/// Never used in tests or with a fixture argument: those use
/// `FixedCloudAccount`.
nonisolated struct CloudKitAccount: CloudAccount {
    func isAvailable() async -> Bool {
        let container = CKContainer(identifier: AppStore.cloudContainerIdentifier)
        let status = try? await container.accountStatus()
        return status == .available
    }
}

/// A fake account with a fixed answer, for fixtures and tests.
nonisolated struct FixedCloudAccount: CloudAccount {
    let available: Bool

    func isAvailable() async -> Bool { available }
}
