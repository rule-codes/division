public import Addition
public import Polarity
public import Rounding
public import Subtraction

public enum Division {}

extension Division {

    @inlinable
    public static func quotient<Value: FixedWidthInteger>(
        _ dividend: Value,
        by divisor: Value
    ) throws(Error) -> (quotient: Value, remainder: Value) {
        guard divisor != .zero else { throw .zero }
        let quotient = dividend.dividedReportingOverflow(by: divisor)
        guard !quotient.overflow else { throw .overflow }
        return (quotient.partialValue, dividend % divisor)
    }

    @inlinable
    public static func exact<Value: FixedWidthInteger>(
        _ dividend: Value,
        by divisor: Value
    ) throws(Error) -> Value {
        let result = try quotient(dividend, by: divisor)
        guard result.remainder == .zero else { throw .inexact }
        return result.quotient
    }

    @inlinable
    public static func euclidean<Value: FixedWidthInteger & SignedInteger>(
        _ dividend: Value,
        by divisor: Value
    ) throws(Error) -> (quotient: Value, remainder: Value) {
        guard divisor >= .zero else { throw .negative }
        let result = try quotient(dividend, by: divisor)
        guard result.remainder < .zero else { return result }
        do {
            return (
                try Subtraction.exact(result.quotient, 1),
                try Addition.exact(result.remainder, divisor)
            )
        } catch { throw .overflow }
    }

}

extension Division.Signed {

    @inlinable
    public static func euclidean<Storage: FixedWidthInteger & UnsignedInteger>(
        magnitude: Storage,
        polarity: Polarity,
        by divisor: Storage
    ) throws(Division.Error) -> (polarity: Polarity, quotient: Storage, remainder: Storage) {
        let result = try Division.quotient(magnitude, by: divisor)
        guard polarity == .negative else {
            return (.positive, result.quotient, result.remainder)
        }
        guard result.remainder != .zero else {
            return (result.quotient == .zero ? .positive : .negative, result.quotient, .zero)
        }
        do {
            return (
                .negative,
                try Addition.exact(result.quotient, 1),
                try Subtraction.exact(divisor, result.remainder)
            )
        } catch { throw .overflow }
    }
}

extension Division {

    public static func rounded<Value: FixedWidthInteger & SignedInteger>(
        _ dividend: Value,
        by divisor: Value,
        rounding: Rounding = .down
    ) throws(Error) -> (quotient: Value, remainder: Value) {
        let result = try quotient(dividend, by: divisor)
        let remainder = result.remainder.magnitude
        guard remainder != 0 else { return result }
        let complement = divisor.magnitude - remainder
        let comparison: Order.Comparison = remainder < complement ? .less : (remainder > complement ? .greater : .equal)
        let negative = (dividend < 0) != (divisor < 0)
        let increment: Bool
        do {
            increment = try rounding.incrementsMagnitude(
                isNegative: negative,
                integralPartIsOdd: result.quotient % 2 != 0,
                fractionComparedToHalf: comparison
            )
        } catch { throw .inexact }
        guard increment else { return result }
        let roundedQuotient =
            negative
            ? result.quotient.subtractingReportingOverflow(1)
            : result.quotient.addingReportingOverflow(1)
        let residual =
            negative
            ? result.remainder.addingReportingOverflow(divisor)
            : result.remainder.subtractingReportingOverflow(divisor)
        guard !roundedQuotient.overflow, !residual.overflow else { throw .overflow }
        return (roundedQuotient.partialValue, residual.partialValue)
    }
}
