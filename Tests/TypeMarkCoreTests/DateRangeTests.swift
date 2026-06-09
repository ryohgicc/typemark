import Foundation
import Testing
@testable import TypeMarkCore

struct DateRangeTests {
    @Test func parsesValidDayRange() throws {
        let range = try TypeMarkDateRange(from: "2024-01-01", through: "2024-01-07")

        #expect(TypeMarkDateFormatting.dayFormatter.string(from: range.startDate) == "2024-01-01")
        #expect(TypeMarkDateFormatting.dayFormatter.string(from: range.endDate) == "2024-01-07")
    }

    @Test func rejectsInvalidDayValue() {
        #expect(throws: TypeMarkDateRangeError.invalidDate) {
            try TypeMarkDateRange(from: "2024-13-01", through: "2024-01-07")
        }
    }

    @Test func rejectsReversedRange() {
        #expect(throws: TypeMarkDateRangeError.reversedRange) {
            try TypeMarkDateRange(from: "2024-01-07", through: "2024-01-01")
        }
    }
}
