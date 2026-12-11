extension WHATWG.URL.Host.Context {

    @frozen public enum Kind: Sendable, Hashable {
        case special
        case nonSpecial
    }
}
