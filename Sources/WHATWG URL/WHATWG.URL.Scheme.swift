import ASCII
public import Byte
public import IETF_RFC_3986
import WHATWG_URL_Form_Encoding

extension WHATWG.URL {

    @frozen public struct Scheme: Hashable {

        public let value: String

        private init(__unchecked: Void, value: String) {
            self.value = value
        }

        public init(_ value: some StringProtocol) throws(Error) {
            self = try String(value).utf8.span.bytes { bytes throws(Error) in try Self(checking: bytes) }
        }

        private init(checking bytes: borrowing Swift::Span<Byte>) throws(Error) {
            if let error = Self.error(in: bytes) {
                throw error
            }
            self.init(lowercasing: bytes)
        }

        init(lowercasing bytes: borrowing Swift::Span<Byte>) {
            self.value = WHATWG.Form_URL_Encoded.PercentEncoding.string(capacity: bytes.count) { append in
                for index in bytes.indices {
                    let byte = bytes[index]
                    append(ASCII.Classification.isUppercase(byte) ? ASCII.Code(unchecked: byte).lowercased().byte : byte)
                }
            }
        }
    }
}

extension WHATWG.URL.Scheme {

    static func error(in bytes: borrowing Swift::Span<Byte>) -> WHATWG.URL.Scheme.Error? {
        guard !bytes.isEmpty else { return .emptyScheme }
        guard ASCII.Classification.isLetter(bytes[0]) else {
            return .mustStartWithAlpha(Character(UnicodeScalar(bytes[0].bitPattern)))
        }
        for index in bytes.indices where !isCharacter(bytes[index]) {
            return .invalidCharacter(Character(UnicodeScalar(bytes[index].bitPattern)))
        }
        return nil
    }

    @inline(__always)
    static func isCharacter(_ byte: Byte) -> Bool {
        ASCII.Classification.isAlphanumeric(byte) || byte == ASCII.Code.plusSign.byte
            || byte == ASCII.Code.hyphen.byte || byte == ASCII.Code.period.byte
    }

    public init<Bytes: Swift::Collection>(ascii bytes: Bytes) throws(Error)
    where Bytes.Element == Byte {
        let stored = bytes.withContiguousStorageIfAvailable { buffer in
            Self.read(unsafe buffer.span)
        }
        switch stored ?? Self.read([Byte](bytes).span) {
        case .success(let scheme): self = scheme
        case .failure(let error): throw error
        }
    }

    private static func read(_ bytes: borrowing Swift::Span<Byte>) -> Result<Self, WHATWG.URL.Scheme.Error> {
        if let error = error(in: bytes) { .failure(error) } else { .success(Self(lowercasing: bytes)) }
    }
}

extension WHATWG.URL.Scheme {

    private static let specialSchemes: [String: IETF.RFC.`3986`.URI.Port?] = [
        "ftp": 21,
        "file": nil,
        "http": 80,
        "https": 443,
        "ws": 80,
        "wss": 443,
    ]

    public static func isSpecial(_ scheme: Self) -> Bool {
        specialSchemes.keys.contains(scheme.value)
    }

    public static func defaultPort(for scheme: Self) -> IETF.RFC.`3986`.URI.Port? {

        specialSchemes[scheme.value].flatMap { $0 }
    }
}

extension WHATWG.URL.Scheme {

    public static let http = Self(__unchecked: (), value: "http")

    public static let https = Self(__unchecked: (), value: "https")

    public static let file = Self(__unchecked: (), value: "file")

    public static let ftp = Self(__unchecked: (), value: "ftp")

    public static let ws = Self(__unchecked: (), value: "ws")

    public static let wss = Self(__unchecked: (), value: "wss")
}

extension WHATWG.URL.Scheme: CustomStringConvertible {

    public var description: String { value }
}
