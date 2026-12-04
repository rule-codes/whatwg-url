extension WHATWG.URL.Domain {

    public enum Error: Swift::Error, Hashable, Sendable {

        case empty

        case notASCII(Character)

        case forbiddenDomainCodePoint(Character)
    }
}
