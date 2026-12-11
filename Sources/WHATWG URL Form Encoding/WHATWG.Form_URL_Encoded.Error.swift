extension WHATWG.Form_URL_Encoded.PercentEncoding {

    @frozen public enum Error: Swift::Error, Hashable, Sendable {

        case invalidPercentEncoding(position: Int, found: String)

        case unexpectedEndOfInput
    }
}
