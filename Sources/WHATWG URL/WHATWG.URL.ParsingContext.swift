extension WHATWG.URL {

    @frozen public struct ParsingContext: Sendable {

        public let base: WHATWG.URL?

        public init(base: WHATWG.URL? = nil) {
            self.base = base
        }
    }
}

extension WHATWG.URL.ParsingContext {

    public static let none = WHATWG.URL.ParsingContext(base: nil)
}
