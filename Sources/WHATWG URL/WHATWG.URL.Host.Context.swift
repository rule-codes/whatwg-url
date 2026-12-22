extension WHATWG.URL.Host {

    @frozen public struct Context {
        public let kind: Kind

        public init(_ kind: Kind) {
            self.kind = kind
        }
    }
}

extension WHATWG.URL.Host.Context {

    public static let special = WHATWG.URL.Host.Context(.special)

    public static let nonSpecial = WHATWG.URL.Host.Context(.nonSpecial)
}

extension WHATWG.URL.Host.Context: Swift.Equatable {}
extension WHATWG.URL.Host.Context: Swift.Hashable {}
