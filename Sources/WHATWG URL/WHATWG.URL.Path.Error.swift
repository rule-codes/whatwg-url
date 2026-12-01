extension WHATWG.URL.Path {

    public enum Error: Swift::Error, Hashable, Sendable {

        case invalidSegment(String)

        case invalidPercentEncoding(String)
    }
}
