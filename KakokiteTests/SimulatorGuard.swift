import Testing

/// Fails every test that is sent to a physical iPhone, such as the owner's
/// phone. On the simulator and on a Mac it does nothing. Every suite that runs
/// on the iPhone has it: `@Suite(.simulatorOnly)`.
struct SimulatorGuard: SuiteTrait, TestTrait, TestScoping {
    struct RunningOnDevice: Error, CustomStringConvertible {
        let description = "Tests never run on a physical iPhone. Use scripts/test.sh."
    }

    var isRecursive: Bool { true }

    func provideScope(
        for test: Test,
        testCase: Test.Case?,
        performing function: @concurrent @Sendable () async throws -> Void
    ) async throws {
        #if targetEnvironment(simulator) || os(macOS)
        try await function()
        #else
        throw RunningOnDevice()
        #endif
    }
}

extension Trait where Self == SimulatorGuard {
    static var simulatorOnly: SimulatorGuard { SimulatorGuard() }
}
