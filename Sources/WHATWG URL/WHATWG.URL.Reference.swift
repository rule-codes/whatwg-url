extension WHATWG.URL {

    @frozen public struct Reference: Hashable, Sendable {

        public let value: String

        public init(_ value: String) {
            self.value = value
        }
    }
}

extension WHATWG.URL.Reference {

    public func resolved(against base: WHATWG.URL) -> WHATWG.URL? {
        WHATWG.URL(parsing: value, base: base)
    }
}

extension WHATWG.URL.Reference: CustomStringConvertible {

    public var description: String { value }
}
