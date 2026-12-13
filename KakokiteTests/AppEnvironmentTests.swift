import Testing
@testable import Kakokite

struct AppEnvironmentTests {

    @Test func fixtureDataArgument() {
        let environment = AppEnvironment(arguments: ["Kakokite", "-FixtureData"])
        #expect(environment.fixtureMode == .data)
        #expect(environment.usesFakeData == true)
    }

    @Test func fixtureEmptyArgument() {
        let environment = AppEnvironment(arguments: ["Kakokite", "-FixtureEmpty"])
        #expect(environment.fixtureMode == .empty)
        #expect(environment.usesFakeData == true)
    }

    @Test func bothArgumentsPreferEmpty() {
        let environment = AppEnvironment(arguments: ["Kakokite", "-FixtureData", "-FixtureEmpty"])
        #expect(environment.fixtureMode == .empty)
    }

    @Test func noArguments() {
        let environment = AppEnvironment(arguments: ["Kakokite"])
        #expect(environment.fixtureMode == .none)
        #expect(environment.usesFakeData == false)
    }

    @Test func unknownArgumentIgnored() {
        let environment = AppEnvironment(arguments: ["Kakokite", "-Something"])
        #expect(environment.fixtureMode == .none)
    }
}
