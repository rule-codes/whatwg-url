extension WHATWG.URL.Scheme {

    @frozen public enum Error: Swift::Error, Hashable, Sendable {

        case emptyScheme

        case mustStartWithAlpha(Character)

        case invalidCharacter(Character)
    }
}
