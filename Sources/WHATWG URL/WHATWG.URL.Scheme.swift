import ASCII
public import Byte
public import IETF_RFC_3986

extension WHATWG.URL {

    @frozen public struct Scheme: Hashable, Sendable {

        public let value: String

        private init(__unchecked: Void, value: String) {
            self.value = value
        }

        public init(_ value: some StringProtocol) throws(Error) {
            guard !value.isEmpty else {
                throw .emptyScheme
            }

            let first = Byte(bitPattern: value.utf8[value.utf8.startIndex])

            guard ASCII.Classification.isLetter(first.bitPattern) else {
                throw .mustStartWithAlpha(Character(UnicodeScalar(first.bitPattern)))
            }

            for byte in value.utf8.dropFirst().lazy.map(Byte.init(bitPattern:)) {
                let isValid =
                    ASCII.Classification.isAlphanumeric(byte.bitPattern) || byte == ASCII.Code.plus.byte
                    || byte == ASCII.Code.hyphen.byte || byte == ASCII.Code.period.byte

                guard isValid else {
                    throw .invalidCharacter(Character(UnicodeScalar(byte.bitPattern)))
                }
            }

            self.init(__unchecked: (), value: value.lowercased())
        }
    }
}

extension WHATWG.URL.Scheme {

    public init<Bytes: Swift::Collection>(ascii bytes: Bytes) throws(Error)
    where Bytes.Element == Byte {
        let parsed = bytes.withContiguousStorageIfAvailable { buffer in
            unsafe Self.parse(ascii: buffer)
        }
        let result =
            parsed
            ?? [Byte](bytes).withUnsafeBufferPointer { buffer in
                unsafe Self.parse(ascii: buffer)
            }
        self = try result.get()
    }

    private static func parse(ascii bytes: UnsafeBufferPointer<Byte>) -> Result<Self, WHATWG.URL.Scheme.Error> {
        guard let first = unsafe bytes.first else {
            return .failure(.emptyScheme)
        }

        guard ASCII.Classification.isLetter(first.bitPattern) else {
            return .failure(.mustStartWithAlpha(Character(UnicodeScalar(first.bitPattern))))
        }

        for index in 1..<bytes.count {
            let byte = unsafe bytes[index]
            let isValid =
                ASCII.Classification.isAlphanumeric(byte.bitPattern) || byte == ASCII.Code.plus.byte
                || byte == ASCII.Code.hyphen.byte || byte == ASCII.Code.period.byte

            guard isValid else {
                return .failure(.invalidCharacter(Character(UnicodeScalar(byte.bitPattern))))
            }
        }

        let value = String(unsafeUninitializedCapacity: bytes.count) { buffer in
            for index in bytes.indices {
                unsafe buffer[index] = ASCII.Code(unchecked: bytes[index]).lowercased().underlying
            }
            return bytes.count
        }
        return .success(Self(__unchecked: (), value: value))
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
