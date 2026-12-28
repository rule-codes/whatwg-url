import ASCII
import Byte

extension WHATWG.URL {

    @frozen public struct Domain: Hashable {

        public let rawValue: String

        public init(_ string: some StringProtocol) throws(Error) {
            guard !string.isEmpty else { throw .empty }
            var lowered = ""
            lowered.reserveCapacity(string.utf8.count)
            for character in string {
                guard character.isASCII else { throw .notASCII(character) }
                guard !character.utf8.contains(where: { Self.isForbidden(Byte(bitPattern: $0)) }) else {
                    throw .forbiddenDomainCodePoint(character)
                }
                lowered.append(character.lowercased())
            }
            self.rawValue = lowered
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
