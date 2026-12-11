extension WHATWG.URL.Path.Context {

    @frozen public enum Kind: Sendable, Hashable {
        case list
        case opaque
    }
}
