extension WHATWG.URL.Domain {

    @frozen public enum Error: Swift::Error, Hashable, Sendable {

        case empty

        case notASCII(Character)

        case forbiddenDomainCodePoint(Character)
    }
}
