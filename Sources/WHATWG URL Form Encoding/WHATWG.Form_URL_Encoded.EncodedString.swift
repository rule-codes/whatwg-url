public import Byte

extension WHATWG.Form_URL_Encoded {

    @frozen public struct EncodedString: Hashable, Sendable, CustomStringConvertible {

        public let rawValue: String

        public init(__unchecked rawValue: String) {
            self.rawValue = rawValue
        }

        public init(encoding string: String, space: SpaceEncoding = .plus) {
            self.rawValue = PercentEncoding.encode(string, space: space)
        }
    }
}

extension WHATWG.Form_URL_Encoded.EncodedString {

    public init<Bytes: Swift::Collection>(ascii bytes: Bytes) where Bytes.Element == Byte {

        self.init(__unchecked: String(decoding: bytes, as: UTF8.self))
    }
}

extension WHATWG.Form_URL_Encoded.EncodedString {

    public func decoded(
        space: WHATWG.Form_URL_Encoded.SpaceEncoding = .plus
    ) throws(WHATWG.Form_URL_Encoded.PercentEncoding.Error) -> String {
        try WHATWG.Form_URL_Encoded.PercentEncoding.decode(rawValue, space: space)
    }

    public var description: String {
        rawValue
    }
}

extension WHATWG.Form_URL_Encoded.EncodedString: ExpressibleByStringLiteral {

    public init(stringLiteral value: String) {

        self.init(__unchecked: value)
    }
}
