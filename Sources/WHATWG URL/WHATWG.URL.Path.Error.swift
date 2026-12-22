extension WHATWG.URL.Path {

    @frozen public enum Error: Swift::Error, Hashable {

        case invalidSegment(String)

        case invalidPercentEncoding(String)
    }
}
