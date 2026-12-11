extension WHATWG.URL.Path {

    @frozen public enum Error: Swift::Error, Hashable, Sendable {

        case invalidSegment(String)

        case invalidPercentEncoding(String)
    }
}
