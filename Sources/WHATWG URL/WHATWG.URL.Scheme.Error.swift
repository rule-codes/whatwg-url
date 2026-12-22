extension WHATWG.URL.Scheme {

    @frozen public enum Error: Swift::Error, Hashable {

        case emptyScheme

        case mustStartWithAlpha(Character)

        case invalidCharacter(Character)
    }
}
