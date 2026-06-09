import Foundation

public struct TypeMarkDateRange: Equatable, Sendable {
    public let startDate: Date
    public let endDate: Date

    public init(from startValue: String, through endValue: String) throws {
        guard
            let startDate = TypeMarkDateFormatting.dayFormatter.date(from: startValue),
            let endDate = TypeMarkDateFormatting.dayFormatter.date(from: endValue)
        else {
            throw TypeMarkDateRangeError.invalidDate
        }

        guard startDate <= endDate else {
            throw TypeMarkDateRangeError.reversedRange
        }

        self.startDate = startDate
        self.endDate = endDate
    }
}

public enum TypeMarkDateRangeError: Error, Equatable, Sendable, LocalizedError {
    case invalidDate
    case reversedRange

    public var errorDescription: String? {
        switch self {
        case .invalidDate:
            return "Use yyyy-MM-dd dates."
        case .reversedRange:
            return "From date must be before or equal to Through date."
        }
    }
}
