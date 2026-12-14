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

    @Test func justLoggedArgument() {
        let environment = AppEnvironment(arguments: ["Kakokite", "-FixtureJustLogged"])
        #expect(environment.fixtureMode == .data)
        #expect(environment.startsJustLogged == true)
    }

    @Test func justLoggedLosesToEmpty() {
        let environment = AppEnvironment(arguments: ["Kakokite", "-FixtureJustLogged", "-FixtureEmpty"])
        #expect(environment.fixtureMode == .empty)
        #expect(environment.startsJustLogged == false)
    }

    @Test func startOnHistoryArgument() {
        let environment = AppEnvironment(arguments: ["Kakokite", "-FixtureData", "-StartOnHistory"])
        #expect(environment.startsOnHistory == true)
        #expect(environment.fixtureMode == .data)
    }

    @Test func startsOnLogWithoutTheArgument() {
        #expect(AppEnvironment(arguments: ["Kakokite", "-FixtureData"]).startsOnHistory == false)
        #expect(AppEnvironment(arguments: ["Kakokite"]).startsOnHistory == false)
    }

    @Test func startOnHistoryWorksWithEveryFixture() {
        #expect(AppEnvironment(arguments: ["Kakokite", "-FixtureEmpty", "-StartOnHistory"]).startsOnHistory == true)
        #expect(AppEnvironment(arguments: ["Kakokite", "-FixtureJustLogged", "-StartOnHistory"]).startsOnHistory == true)
        #expect(AppEnvironment(arguments: ["Kakokite", "-StartOnHistory"]).fixtureMode == .none)
    }
}
