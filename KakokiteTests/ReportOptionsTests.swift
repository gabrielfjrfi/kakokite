import Testing
@testable import Kakokite

/// What the Report screen offers for a period.
@Suite(.simulatorOnly) struct ReportOptionsTests {

    @Test func fiberOptionHiddenWithoutMovements() {
        #expect(!ReportOptions.showsFiberOption(fiberReadable: true, movementCount: 0))
        #expect(!ReportOptions.showsFiberOption(fiberReadable: false, movementCount: 0))
    }

    @Test func fiberOptionShownWithMovementsWhenFiberCanBeRead() {
        #expect(ReportOptions.showsFiberOption(fiberReadable: true, movementCount: 1))
        #expect(!ReportOptions.showsFiberOption(fiberReadable: false, movementCount: 1))
    }
}
