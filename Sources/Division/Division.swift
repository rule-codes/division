public import Addition
public import Polarity
public import Rounding
public import Subtraction

public enum Division {}

extension Division {

    @inlinable
    public static func quotient<Value: BinaryInteger>(
        _ dividend: Value,
        by divisor: Value
    ) throws(Error) -> (quotient: Value, remainder: Value) {
        guard divisor != .zero else { throw .zero }
        if Value.isSigned, divisor < .zero, divisor.magnitude == 1, dividend < .zero, Value(exactly: dividend.magnitude) == nil {
            throw .overflow
        }
        return dividend.quotientAndRemainder(dividingBy: divisor)
    }

    @inlinable
    public static func exact<Value: BinaryInteger>(
        _ dividend: Value,
        by divisor: Value
    ) throws(Error) -> Value {
        let result = try quotient(dividend, by: divisor)
        guard result.remainder == .zero else { throw .inexact }
        return result.quotient
    }

    @inlinable
    public static func euclidean<Value: BinaryInteger>(
        _ dividend: Value,
        by divisor: Value
    ) throws(Error) -> (quotient: Value, remainder: Value) {
        guard divisor >= .zero else { throw .negative }
        let result = try quotient(dividend, by: divisor)
        guard result.remainder < .zero else { return result }
        return (result.quotient - 1, result.remainder + divisor)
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

    @inlinable
    public static func rounded<Value: BinaryInteger>(
        _ dividend: Value,
        by divisor: Value,
        rounding: Rounding = .down
    ) throws(Error) -> (quotient: Value, remainder: (polarity: Polarity, magnitude: Value.Magnitude)) {
        let result = try stepped(dividend, by: divisor, rounding: rounding)
        let magnitude = result.remainder.magnitude
        guard result.stepped else {
            return (result.quotient, (result.remainder < .zero ? .negative : .positive, magnitude))
        }
        return (result.quotient, (dividend < .zero ? .positive : .negative, divisor.magnitude - magnitude))
    }

    @inlinable
    public static func rounded<Value: SignedInteger>(
        _ dividend: Value,
        by divisor: Value,
        rounding: Rounding = .down
    ) throws(Error) -> (quotient: Value, remainder: Value) {
        let result = try stepped(dividend, by: divisor, rounding: rounding)
        guard result.stepped else { return (result.quotient, result.remainder) }
        let negative = (dividend < .zero) != (divisor < .zero)
        return (result.quotient, negative ? result.remainder + divisor : result.remainder - divisor)
    }

    @inlinable
    static func stepped<Value: BinaryInteger>(
        _ dividend: Value,
        by divisor: Value,
        rounding: Rounding
    ) throws(Error) -> (quotient: Value, remainder: Value, stepped: Bool) {
        let result = try quotient(dividend, by: divisor)
        guard result.remainder != .zero else { return (result.quotient, result.remainder, false) }
        let remainder = result.remainder.magnitude
        let complement = divisor.magnitude - remainder
        let comparison: Order.Comparison = remainder < complement ? .less : (remainder > complement ? .greater : .equal)
        let negative = (dividend < .zero) != (divisor < .zero)
        let odd = (result.quotient.words.first ?? 0) & 1 != 0
        let increment: Bool
        do {
            increment = try rounding.increments(sign: negative ? .minus : .plus, parity: odd ? .odd : .even, fraction: comparison)
        } catch { throw .inexact }
        guard increment else { return (result.quotient, result.remainder, false) }
        return (negative ? result.quotient - 1 : result.quotient + 1, result.remainder, true)
    }
}
