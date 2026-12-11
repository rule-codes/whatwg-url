extension WHATWG.Form_URL_Encoded {

    @frozen public enum SpaceEncoding: Sendable, Hashable {

        case plus

        case percentEscaped
    }
}
