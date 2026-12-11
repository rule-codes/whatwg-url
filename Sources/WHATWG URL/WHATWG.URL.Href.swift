extension WHATWG.URL {

    @frozen public struct Href: Hashable, Sendable {

        public let value: String

        private init(__unchecked: Void, value: String) {
            self.value = value
        }

        public init(_ url: WHATWG.URL) {

            self.init(__unchecked: (), value: url.description)
        }
    }
}

extension WHATWG.URL.Href {

    public init(_ string: some StringProtocol) throws(WHATWG.URL.Error) {
        self.init(try WHATWG.URL(string))
    }
}

extension WHATWG.URL.Href: CustomStringConvertible {

    public var description: String { value }
}
