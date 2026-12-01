import Addition
import Polarity
import Rounding
import Subtraction

extension Division {
    public enum Error: Swift::Error, Hashable, Sendable {
        case zero
        case negative
        case overflow
        case inexact
    }
}
