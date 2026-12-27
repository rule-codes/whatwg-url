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
            try self.init(checking: value.utf8)
        }

        private init<Bytes: Swift::Collection<UInt8>>(checking bytes: Bytes) throws(Error) {
            if let error = Self.error(in: bytes) {
                throw error
            }
            self.init(lowercasing: bytes)
        }

        init<Bytes: Swift::Collection<UInt8>>(lowercasing bytes: Bytes) {
            guard bytes.contains(where: ASCII.Classification.isUppercase) else {
                self.value = String(decoding: bytes, as: UTF8.self)
                return
            }
            self.value = WHATWG.Form_URL_Encoded.PercentEncoding.string(capacity: bytes.count) { append in
                for byte in bytes {
                    append(ASCII.Classification.isUppercase(byte) ? byte | 0x20 : byte)
                }
            }
        }
    }
}

extension WHATWG.URL.Scheme {

    static func error<Bytes: Swift::Collection<UInt8>>(in bytes: Bytes) -> WHATWG.URL.Scheme.Error? {
        guard let first = bytes.first else { return .emptyScheme }
        guard ASCII.Classification.isLetter(first) else {
            return .mustStartWithAlpha(Character(UnicodeScalar(first)))
        }
        for byte in bytes where !isCharacter(byte) {
            return .invalidCharacter(Character(UnicodeScalar(byte)))
        }
        return nil
    }

    @inline(__always)
    static func isCharacter(_ byte: UInt8) -> Bool {
        ASCII.Classification.isAlphanumeric(byte) || byte == ASCII.Character.Graphic.plusSign
            || byte == ASCII.Character.Graphic.hyphen || byte == ASCII.Character.Graphic.period
    }

    public init<Bytes: Swift::Collection>(ascii bytes: Bytes) throws(Error)
    where Bytes.Element == Byte {
        let stored = bytes.withContiguousStorageIfAvailable { buffer in
            unsafe Self.read(UnsafeRawBufferPointer(buffer))
        }
        switch stored ?? Self.read(bytes.map { $0.bitPattern }) {
        case .success(let scheme): self = scheme
        case .failure(let error): throw error
        }
    }

    private static func read<Bytes: Swift::Collection<UInt8>>(
        _ bytes: Bytes
    ) -> Result<Self, WHATWG.URL.Scheme.Error> {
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
