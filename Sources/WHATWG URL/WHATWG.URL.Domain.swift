import ASCII
import Byte
import Unicode_IDNA

extension WHATWG.URL {

    @frozen public struct Domain: Hashable {

        public let rawValue: String

        public init(_ string: some StringProtocol) throws(Error) {
            let name = try Self.ascii(String(string))
            guard !name.isEmpty else { throw .empty }
            if let forbidden = name.utf8.first(where: { Self.isForbidden(Byte(bitPattern: $0)) }) {
                throw .forbiddenDomainCodePoint(Character(UnicodeScalar(forbidden)))
            }
            self.rawValue = name
        }
    }
}

extension WHATWG.URL.Domain {

    private static func ascii(_ text: String) throws(Error) -> String {
        guard !text.utf8.allSatisfy({ ASCII.Validation.isASCII(Byte(bitPattern: $0)) }) else {
            return text.lowercased()
        }
        let processing = Unicode.IDNA.Processing(
            checksHyphens: false,
            usesSTD3ASCIIRules: false,
            verifiesDNSLength: false
        )
        do throws(Unicode.IDNA.Error) {
            return try processing.toASCII(text)
        } catch {
            throw .invalidName(error)
        }
    }
}

extension WHATWG.URL.Domain {

    private static func isForbidden(_ byte: Byte) -> Bool {
        WHATWG.URL.Host.isForbidden(byte) || ASCII.Classification.isControl(byte) || byte == ASCII.Code.percentSign.byte
    }
}

extension WHATWG.URL.Domain: CustomStringConvertible {

    public var description: String { rawValue }
}
