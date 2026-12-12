#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Division
    import Testing

    extension Allocations {
        @Test
        func `Division.Signed.euclidean(magnitude:polarity:by:)`() {
            Self.record("Division.Signed.euclidean(magnitude:polarity:by:)", expected: 0) {
                Benchmark.consume(Result { () throws(Division.Error) in try Division.Signed.euclidean(magnitude: UInt(7), polarity: .negative, by: 2) })
            }
        }
    }
#endif
