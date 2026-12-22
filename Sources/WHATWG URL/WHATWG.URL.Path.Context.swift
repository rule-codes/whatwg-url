extension WHATWG.URL.Path {

    @frozen public struct Context {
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

extension WHATWG.URL.Path.Context: Swift.Equatable {}
extension WHATWG.URL.Path.Context: Swift.Hashable {}
