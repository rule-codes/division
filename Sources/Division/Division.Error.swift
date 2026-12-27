extension Division {
    public enum Error: Swift::Error, Hashable {
        case zero
        case negative
        case overflow
        case inexact
    }
}
