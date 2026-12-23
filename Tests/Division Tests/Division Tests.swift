import Division
import Polarity
import Testing

@Suite
struct `Division Tests` {
    static let rules: [Rounding] = [
        .down, .up, .zero, .away,
        .nearest(.down), .nearest(.up), .nearest(.zero), .nearest(.away), .even,
        .odd, .exact,
    ]

    static func oracle(_ dividend: Int, _ divisor: Int, _ rule: Rounding) -> Int? {
        var lower = dividend / divisor
        if dividend % divisor != 0 && (dividend < 0) != (divisor < 0) { lower -= 1 }
        let above = (dividend - lower * divisor).magnitude
        guard above != 0 else { return lower }
        let upper = lower + 1
        let positive = (dividend < 0) == (divisor < 0)
        let inward = positive ? lower : upper
        let outward = positive ? upper : lower
        switch rule {
        case .direction(.down): return lower
        case .direction(.up): return upper
        case .direction(.zero): return inward
        case .direction(.away): return outward
        case .odd: return lower % 2 != 0 ? lower : upper
        case .exact: return nil

        case .nearest(let tie):
            if above * 2 < divisor.magnitude { return lower }
            if above * 2 > divisor.magnitude { return upper }
            switch tie {
            case .down: return lower
            case .up: return upper
            case .zero: return inward
            case .away: return outward
            case .even: return lower % 2 == 0 ? lower : upper
            }
        }
    }

    static func generic<Value: BinaryInteger>(
        _ dividend: Value,
        by divisor: Value,
        rounding: Rounding
    ) throws(Division.Error) -> (quotient: Value, remainder: (polarity: Polarity, magnitude: Value.Magnitude)) {
        try Division.rounded(dividend, by: divisor, rounding: rounding)
    }

    static func genericEuclidean<Value: BinaryInteger>(
        _ dividend: Value,
        by divisor: Value
    ) throws(Division.Error) -> (quotient: Value, remainder: Value) {
        try Division.euclidean(dividend, by: divisor)
    }

    @Test
    func `Int8 Euclidean division agrees with a wider integer oracle`() throws {
        for dividend in Int16(-128)...127 {
            for divisor in Int16(1)...127 {
                let expected = dividend >= 0 ? dividend / divisor : (dividend - divisor + 1) / divisor
                let result = try Division.euclidean(Int8(dividend), by: Int8(divisor))
                #expect(Int16(result.quotient) == expected)
                #expect(Int16(result.remainder) == dividend - expected * divisor)
                #expect(result.remainder >= 0 && result.remainder < divisor)
            }
        }
    }

    @Test
    func `signed magnitude division preserves the full unsigned range`() throws {
        for magnitude in UInt16(0)...255 {
            for divisor in UInt16(1)...255 {
                for polarity: Polarity in [.positive, .negative] {
                    let dividend = polarity == .positive ? Int16(magnitude) : -Int16(magnitude)
                    let base = Int16(divisor)
                    let expected = dividend >= 0 ? dividend / base : (dividend - base + 1) / base
                    let result = try Division.Signed.euclidean(
                        magnitude: UInt8(magnitude),
                        polarity: polarity,
                        by: UInt8(divisor)
                    )
                    #expect(result.polarity == (expected < 0 ? .negative : .positive))
                    #expect(UInt16(result.quotient) == expected.magnitude)
                    #expect(Int16(result.remainder) == dividend - expected * base)
                }
            }
        }
    }

    @Test
    func `invalid division and exactness have explicit failures`() {
        #expect(throws: Division.Error.zero) { try Division.exact(UInt128(0), by: 0) }
        #expect(throws: Division.Error.overflow) { try Division.quotient(Int128.min, by: -1) }
        #expect(throws: Division.Error.inexact) { try Division.exact(Int128(-7), by: 3) }
        #expect(throws: Division.Error.negative) { try Division.euclidean(Int128(7), by: -3) }
    }

    @Test
    func `full-width boundaries remain exact`() throws {
        let result = try Division.euclidean(Int128.min, by: 3)
        #expect(result.quotient == Int128.min / 3 - 1)
        #expect(result.remainder == 1)
        #expect(try Division.exact(Int128.min, by: 1) == .min)
        let full = try Division.Signed.euclidean(magnitude: UInt128.max, polarity: .negative, by: 1)
        #expect(full.quotient == .max && full.remainder == 0 && full.polarity == .negative)
    }

    @Test(arguments: `Division Tests`.rules)
    func `every Int8 pair rounds as the exact rational does`(rule: Rounding) {
        var failures: [String] = []
        for dividend in -128...127 {
            for divisor in -128...127 {
                let got: (quotient: Int, remainder: Int)?
                var thrown: Division.Error?
                do throws(Division.Error) {
                    let result = try Division.rounded(Int8(dividend), by: Int8(divisor), rounding: rule)
                    got = (Int(result.quotient), Int(result.remainder))
                } catch {
                    got = nil
                    thrown = error
                }
                if divisor == 0 {
                    if thrown != .zero { failures.append("\(dividend)/0") }
                } else if dividend == -128 && divisor == -1 {
                    if thrown != .overflow { failures.append("least by minus one") }
                } else if let quotient = Self.oracle(dividend, divisor, rule) {
                    if got?.quotient != quotient || got?.remainder != dividend - quotient * divisor {
                        failures.append("\(dividend)/\(divisor)")
                    }
                } else if thrown != .inexact {
                    failures.append("\(dividend)/\(divisor) is inexact")
                }
            }
        }
        #expect(failures == [])
    }

    @Test(arguments: `Division Tests`.rules)
    func `every UInt8 pair rounds as the exact rational does`(rule: Rounding) {
        var failures: [String] = []
        for dividend in 0...255 {
            for divisor in 0...255 {
                var got: (quotient: Int, remainder: Int)?
                var thrown: Division.Error?
                do throws(Division.Error) {
                    let result = try Division.rounded(UInt8(dividend), by: UInt8(divisor), rounding: rule)
                    let magnitude = Int(result.remainder.magnitude)
                    let remainder = result.remainder.polarity == .negative ? -magnitude : magnitude
                    if magnitude == 0 && result.remainder.polarity == .negative { failures.append("negative zero") }
                    got = (Int(result.quotient), remainder)
                } catch {
                    thrown = error
                }
                if divisor == 0 {
                    if thrown != .zero { failures.append("\(dividend)/0") }
                } else if let quotient = Self.oracle(dividend, divisor, rule) {
                    if got?.quotient != quotient || got?.remainder != dividend - quotient * divisor {
                        failures.append("\(dividend)/\(divisor)")
                    }
                } else if thrown != .inexact {
                    failures.append("\(dividend)/\(divisor) is inexact")
                }
            }
        }
        #expect(failures == [])
    }

    @Test(arguments: `Division Tests`.rules)
    func `an arbitrary-width type rounds as the exact rational does`(rule: Rounding) {
        var failures: [String] = []
        for dividend in -40...40 {
            for divisor in -12...12 where divisor != 0 {
                let expected = Self.oracle(dividend, divisor, rule)
                var signed: (quotient: Unbounded, remainder: Unbounded)?
                var generic: (quotient: Unbounded, remainder: (polarity: Polarity, magnitude: Unbounded))?
                do throws(Division.Error) {
                    signed = try Division.rounded(Unbounded(dividend), by: Unbounded(divisor), rounding: rule)
                    generic = try Self.generic(Unbounded(dividend), by: Unbounded(divisor), rounding: rule)
                } catch {
                    #expect(error == .inexact)
                }
                if signed?.quotient != expected.map({ Unbounded($0) })
                    || signed?.remainder != expected.map({ Unbounded(dividend - $0 * divisor) })
                    || generic?.quotient != signed?.quotient
                    || generic?.remainder.magnitude != signed?.remainder.magnitude
                    || generic.map({ $0.remainder.polarity == .negative }) != signed.map({ $0.remainder < 0 })
                {
                    failures.append("\(dividend)/\(divisor)")
                }
            }
        }
        #expect(failures == [])
    }

    @Test(arguments: `Division Tests`.rules)
    func `an arbitrary-width type rounds values no fixed width holds`(rule: Rounding) throws {
        let whole = Unbounded(1) << 130
        let divisor = (Unbounded(1) << 70) + 2
        let half = divisor / 2
        for part in [Unbounded(1), half - 1, half, half + 1, divisor - 1] {
            let small = part == half ? 2 : (part < half ? 1 : 3)
            let dividend = whole * divisor + part
            #expect(dividend > Unbounded(UInt128.max))
            guard let step = Self.oracle(small, 4, rule) else {
                #expect(throws: Division.Error.inexact) { try Division.rounded(dividend, by: divisor, rounding: rule) }
                continue
            }
            let result = try Division.rounded(dividend, by: divisor, rounding: rule)
            #expect(result.quotient == whole + Unbounded(step))
            #expect(result.quotient * divisor + result.remainder == dividend)
        }
    }

    @Test
    func `the least value by minus one overflows for every bounded signed type`() {
        #expect(throws: Division.Error.overflow) { try Division.quotient(Int8.min, by: -1) }
        #expect(throws: Division.Error.overflow) { try Division.exact(Int.min, by: -1) }
        #expect(throws: Division.Error.overflow) { try Division.rounded(Int128.min, by: -1, rounding: .up) }
        #expect(throws: Division.Error.overflow) { try Self.generic(Int8.min, by: -1, rounding: .down) }
        #expect(throws: Division.Error.overflow) { try Self.generic(Int.min, by: -1, rounding: .down) }
        #expect(throws: Division.Error.negative) { try Self.genericEuclidean(Int8.min, by: -1) }
    }

    @Test
    func `an arbitrary-width type has no least value`() throws {
        let quotient = try Division.quotient(Unbounded(Int128.min), by: -1).quotient
        #expect(quotient == Unbounded(UInt128(1) << 127))
    }

    @Test
    func `a divisor of zero fails for every integer type`() {
        #expect(throws: Division.Error.zero) { try Division.rounded(UInt(1), by: 0) }
        #expect(throws: Division.Error.zero) { try Division.rounded(Unbounded(1), by: 0) }
        #expect(throws: Division.Error.zero) { try Self.generic(Unbounded(1), by: 0, rounding: .exact) }
        #expect(throws: Division.Error.zero) { try Division.euclidean(UInt8(1), by: 0) }
        #expect(throws: Division.Error.zero) { try Division.euclidean(Unbounded(1), by: 0) }
    }

    @Test
    func `every UInt8 pair divides as Euclidean division does`() throws {
        var failures: [String] = []
        for dividend in UInt8.min...UInt8.max {
            for divisor in 1...UInt8.max {
                let result = try Division.euclidean(dividend, by: divisor)
                if result.quotient != dividend / divisor || result.remainder != dividend % divisor {
                    failures.append("\(dividend)/\(divisor)")
                }
            }
        }
        #expect(failures == [])
    }

    @Test
    func `an arbitrary-width type divides as Euclidean division does`() throws {
        for dividend in -40...40 {
            for divisor in 1...12 {
                let result = try Division.euclidean(Unbounded(dividend), by: Unbounded(divisor))
                #expect(result.remainder >= 0 && result.remainder < Unbounded(divisor))
                #expect(result.quotient * Unbounded(divisor) + result.remainder == Unbounded(dividend))
            }
        }
        #expect(throws: Division.Error.negative) { try Division.euclidean(Unbounded(1), by: -1) }
    }
}
