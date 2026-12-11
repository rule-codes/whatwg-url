extension WHATWG.URL.Path {

    @frozen public struct Context: Sendable {
        public let kind: Kind

        public init(_ kind: Kind = .list) {
            self.kind = kind
        }
    }
}

extension WHATWG.URL.Path.Context {

    public static let list = Self(.list)

    public static let opaque = Self(.opaque)
}
