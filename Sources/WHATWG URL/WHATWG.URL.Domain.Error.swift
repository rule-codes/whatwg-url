public import Unicode_IDNA

extension WHATWG.URL.Domain {

    @frozen public enum Error: Swift::Error, Hashable {

        case empty

        case invalidName(Unicode.IDNA.Error)

        case forbiddenDomainCodePoint(Character)
    }
}
