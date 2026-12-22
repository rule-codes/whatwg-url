extension WHATWG.URL.Domain {

    @frozen public enum Error: Swift::Error, Hashable {

        case empty

        case notASCII(Character)

        case forbiddenDomainCodePoint(Character)
    }
}
