extension WHATWG.URL {

    @frozen public struct Domain: Hashable, Sendable {

        public let rawValue: String

        public init(_ string: some StringProtocol) throws(Error) {
            guard !string.isEmpty else { throw .empty }
            var lowered = ""
            lowered.reserveCapacity(string.utf8.count)
            for character in string {
                guard character.isASCII else { throw .notASCII(character) }
                guard !Self.isForbidden(character) else {
                    throw .forbiddenDomainCodePoint(character)
                }
                lowered.append(character.lowercased())
            }
            self.rawValue = lowered
        }
    }
}

extension WHATWG.URL.Domain {

    private static func isForbidden(_ character: Character) -> Bool {
        guard let byte = character.utf8.first else { return false }
        switch byte {
        case 0x00...0x20, 0x7F:
            return true

        case 0x23, 0x25, 0x2F, 0x3A, 0x3C, 0x3E, 0x3F, 0x40, 0x5B, 0x5C, 0x5D, 0x5E, 0x7C:
            return true

        default:
            return false
        }
    }
}

extension WHATWG.URL.Domain: CustomStringConvertible {

    public var description: String { rawValue }
}
