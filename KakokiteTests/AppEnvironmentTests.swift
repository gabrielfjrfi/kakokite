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

    @Test func noHealthArgument() {
        let environment = AppEnvironment(arguments: ["Kakokite", "-FixtureNoHealth"])
        #expect(environment.fixtureMode == .data)
        #expect(environment.fixtureFiber == .notConnected)
        #expect(environment.usesFakeData == true)
        #expect(environment.startsJustLogged == false)
    }

    @Test func noFiberArgument() {
        let environment = AppEnvironment(arguments: ["Kakokite", "-FixtureNoFiber"])
        #expect(environment.fixtureMode == .data)
        #expect(environment.fixtureFiber == .noData)
        #expect(environment.usesFakeData == true)
    }

    @Test func otherFixturesHaveMadeUpFiber() {
        #expect(AppEnvironment(arguments: ["Kakokite", "-FixtureData"]).fixtureFiber == .data)
        #expect(AppEnvironment(arguments: ["Kakokite", "-FixtureJustLogged"]).fixtureFiber == .data)
        // Empty because there are no entries, not because there is no fiber.
        #expect(AppEnvironment(arguments: ["Kakokite", "-FixtureEmpty"]).fixtureFiber == .data)
        #expect(AppEnvironment(arguments: ["Kakokite", "-FixtureEmpty", "-FixtureNoHealth"]).fixtureFiber == .data)
    }

    @Test func realDataHasNoFiberSource() {
        #expect(AppEnvironment(arguments: ["Kakokite"]).fixtureFiber == nil)
        #expect(AppEnvironment(arguments: ["Kakokite", "-StartOnTrends"]).fixtureFiber == nil)
    }

    @Test func startOnTrendsArgument() {
        let environment = AppEnvironment(arguments: ["Kakokite", "-FixtureData", "-StartOnTrends"])
        #expect(environment.startsOnTrends == true)
        #expect(environment.startsOnHistory == false)
        #expect(environment.fixtureMode == .data)
        #expect(AppEnvironment(arguments: ["Kakokite", "-FixtureData"]).startsOnTrends == false)
        #expect(AppEnvironment(arguments: ["Kakokite", "-FixtureNoHealth", "-StartOnTrends"]).startsOnTrends == true)
        #expect(AppEnvironment(arguments: ["Kakokite", "-FixtureEmpty", "-StartOnTrends"]).startsOnTrends == true)
        #expect(AppEnvironment(arguments: ["Kakokite", "-StartOnTrends"]).fixtureMode == .none)
    }

    @Test func startOnReportArgument() {
        let environment = AppEnvironment(arguments: ["Kakokite", "-FixtureData", "-StartOnReport"])
        #expect(environment.startsOnReport == true)
        #expect(environment.startsOnTrends == false)
        #expect(environment.fixtureMode == .data)
        #expect(AppEnvironment(arguments: ["Kakokite", "-FixtureData"]).startsOnReport == false)
        #expect(AppEnvironment(arguments: ["Kakokite", "-FixtureNoHealth", "-StartOnReport"]).startsOnReport == true)
        #expect(AppEnvironment(arguments: ["Kakokite", "-FixtureNoHealth", "-StartOnReport"]).fixtureFiber == .notConnected)
        #expect(AppEnvironment(arguments: ["Kakokite", "-StartOnReport"]).fixtureMode == .none)
    }
}
