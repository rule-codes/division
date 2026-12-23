struct Unbounded {
    private var negative: Bool
    private var limbs: [UInt]

    private init(negative: Bool, limbs: [UInt]) {
        var limbs = limbs
        while limbs.last == 0 { limbs.removeLast() }
        self.negative = negative && !limbs.isEmpty
        self.limbs = limbs
    }
}

extension Unbounded {
    private static func less(_ lhs: [UInt], _ rhs: [UInt]) -> Bool {
        guard lhs.count == rhs.count else { return lhs.count < rhs.count }
        for index in lhs.indices.reversed() where lhs[index] != rhs[index] {
            return lhs[index] < rhs[index]
        }
        return false
    }

    private static func sum(_ lhs: [UInt], _ rhs: [UInt]) -> [UInt] {
        var result: [UInt] = []
        var carry: UInt = 0
        for index in 0..<Swift.max(lhs.count, rhs.count) {
            let (first, one) = (index < lhs.count ? lhs[index] : 0).addingReportingOverflow(index < rhs.count ? rhs[index] : 0)
            let (second, two) = first.addingReportingOverflow(carry)
            result.append(second)
            carry = one || two ? 1 : 0
        }
        if carry != 0 { result.append(carry) }
        return result
    }

    private static func difference(_ lhs: [UInt], _ rhs: [UInt]) -> [UInt] {
        var result: [UInt] = []
        var borrow: UInt = 0
        for index in lhs.indices {
            let (first, one) = lhs[index].subtractingReportingOverflow(index < rhs.count ? rhs[index] : 0)
            let (second, two) = first.subtractingReportingOverflow(borrow)
            result.append(second)
            borrow = one || two ? 1 : 0
        }
        while result.last == 0 { result.removeLast() }
        return result
    }

    private static func divide(_ lhs: [UInt], _ rhs: [UInt]) -> (quotient: [UInt], remainder: [UInt]) {
        precondition(!rhs.isEmpty, "division by zero")
        var quotient = [UInt](repeating: 0, count: lhs.count)
        var remainder: [UInt] = []
        for index in (0..<(lhs.count * UInt.bitWidth)).reversed() {
            let bit = (lhs[index / UInt.bitWidth] >> (index % UInt.bitWidth)) & 1
            remainder = sum(remainder, remainder)
            if bit != 0 { remainder = sum(remainder, [1]) }
            if !less(remainder, rhs) {
                remainder = difference(remainder, rhs)
                quotient[index / UInt.bitWidth] |= 1 << (index % UInt.bitWidth)
            }
        }
        return (quotient, remainder)
    }

    private var complement: [UInt] {
        var result = limbs + [0]
        guard negative else { return result }
        var carry = true
        for index in result.indices {
            (result[index], carry) = (~result[index]).addingReportingOverflow(carry ? 1 : 0)
        }
        return result
    }

    private init(complement: [UInt]) {
        guard let last = complement.last, Int(bitPattern: last) < 0 else {
            self.init(negative: false, limbs: complement)
            return
        }
        var carry = true
        var limbs: [UInt] = []
        for word in complement {
            let (value, overflow) = (~word).addingReportingOverflow(carry ? 1 : 0)
            limbs.append(value)
            carry = overflow
        }
        self.init(negative: true, limbs: limbs)
    }

    private static func bitwise(_ lhs: Self, _ rhs: Self, _ operation: (UInt, UInt) -> UInt) -> Self {
        let (left, right) = (lhs.complement, rhs.complement)
        let count = Swift.max(left.count, right.count)
        return Self(
            complement: (0..<count).map { index in
                operation(
                    index < left.count ? left[index] : (lhs.negative ? .max : 0),
                    index < right.count ? right[index] : (rhs.negative ? .max : 0)
                )
            }
        )
    }
}

extension Unbounded: ExpressibleByIntegerLiteral {
    init(integerLiteral value: Int) { self.init(value) }
}

extension Unbounded: Hashable, Comparable {
    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.negative == rhs.negative && lhs.limbs == rhs.limbs
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
        guard lhs.negative == rhs.negative else { return lhs.negative }
        return lhs.negative ? less(rhs.limbs, lhs.limbs) : less(lhs.limbs, rhs.limbs)
    }
}

extension Unbounded: SignedInteger {
    static var isSigned: Bool { true }

    init<T: BinaryInteger>(_ source: T) {
        self.init(negative: source < (0 as T), limbs: Array(source.magnitude.words))
    }

    init?<T: BinaryInteger>(exactly source: T) { self.init(source) }

    init<T: BinaryInteger>(truncatingIfNeeded source: T) { self.init(source) }

    init<T: BinaryInteger>(clamping source: T) { self.init(source) }

    init<T: BinaryFloatingPoint>(_ source: T) { self.init(Int(source)) }

    init?<T: BinaryFloatingPoint>(exactly source: T) {
        guard let value = Int(exactly: source) else { return nil }
        self.init(value)
    }

    var magnitude: Self { Self(negative: false, limbs: limbs) }

    var words: [UInt] {
        var result = complement
        let filler: UInt = negative ? .max : 0
        while result.count > 1, result.last == filler, (Int(bitPattern: result[result.count - 2]) < 0) == negative {
            result.removeLast()
        }
        return result
    }

    var bitWidth: Int { words.count * UInt.bitWidth }

    var trailingZeroBitCount: Int {
        guard let index = limbs.firstIndex(where: { $0 != 0 }) else { return bitWidth }
        return index * UInt.bitWidth + limbs[index].trailingZeroBitCount
    }

    static func + (lhs: Self, rhs: Self) -> Self {
        if lhs.negative == rhs.negative { return Self(negative: lhs.negative, limbs: sum(lhs.limbs, rhs.limbs)) }
        if less(lhs.limbs, rhs.limbs) { return Self(negative: rhs.negative, limbs: difference(rhs.limbs, lhs.limbs)) }
        return Self(negative: lhs.negative, limbs: difference(lhs.limbs, rhs.limbs))
    }

    static func - (lhs: Self, rhs: Self) -> Self {
        lhs + Self(negative: !rhs.negative, limbs: rhs.limbs)
    }

    static func * (lhs: Self, rhs: Self) -> Self {
        var result: [UInt] = []
        for (offset, left) in lhs.limbs.enumerated() {
            for (position, right) in rhs.limbs.enumerated() {
                let product = left.multipliedFullWidth(by: right)
                let shift = [UInt](repeating: 0, count: offset + position)
                result = sum(result, shift + [product.low, product.high])
                while result.last == 0 { result.removeLast() }
            }
        }
        return Self(negative: lhs.negative != rhs.negative, limbs: result)
    }

    static func / (lhs: Self, rhs: Self) -> Self {
        Self(negative: lhs.negative != rhs.negative, limbs: divide(lhs.limbs, rhs.limbs).quotient)
    }

    static func % (lhs: Self, rhs: Self) -> Self {
        Self(negative: lhs.negative, limbs: divide(lhs.limbs, rhs.limbs).remainder)
    }

    static func += (lhs: inout Self, rhs: Self) { lhs = lhs + rhs }

    static func -= (lhs: inout Self, rhs: Self) { lhs = lhs - rhs }

    static func *= (lhs: inout Self, rhs: Self) { lhs = lhs * rhs }

    static func /= (lhs: inout Self, rhs: Self) { lhs = lhs / rhs }

    static func %= (lhs: inout Self, rhs: Self) { lhs = lhs % rhs }

    static func &= (lhs: inout Self, rhs: Self) { lhs = bitwise(lhs, rhs, &) }

    static func |= (lhs: inout Self, rhs: Self) { lhs = bitwise(lhs, rhs, |) }

    static func ^= (lhs: inout Self, rhs: Self) { lhs = bitwise(lhs, rhs, ^) }

    static prefix func ~ (value: Self) -> Self { Self(0) - value - Self(1) }

    static func <<= <Count: BinaryInteger>(lhs: inout Self, rhs: Count) {
        if rhs < (0 as Count) {
            lhs >>= rhs.magnitude
            return
        }
        for _ in 0..<Int(rhs) { lhs += lhs }
    }

    static func >>= <Count: BinaryInteger>(lhs: inout Self, rhs: Count) {
        if rhs < (0 as Count) {
            lhs <<= rhs.magnitude
            return
        }
        for _ in 0..<Int(rhs) {
            let half = lhs / Self(2)
            lhs = lhs.negative && lhs % Self(2) != Self(0) ? half - Self(1) : half
        }
    }
}
