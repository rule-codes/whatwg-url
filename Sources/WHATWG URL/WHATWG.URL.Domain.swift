extension WHATWG.URL {

    /// A domain of the URL Standard (§3.1): a non-empty ASCII string that
    /// identifies a realm within a network.
    ///
    /// The host parser lowercases ASCII letters, as UTS #46 mapping does, and
    /// refuses a forbidden domain code point. Label and name lengths are not
    /// checked: the URL Standard leaves DNS length limits off when it is not
    /// strict.
    public struct Domain: Hashable, Sendable {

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

    public enum Error: Swift::Error, Hashable, Sendable {

        case empty

        case notASCII(Character)

        case forbiddenDomainCodePoint(Character)
    }
}

extension WHATWG.URL.Domain {

    /// A forbidden domain code point: a forbidden host code point, a C0
    /// control, U+0025 (%) or U+007F DELETE.
    private static func isForbidden(_ character: Character) -> Bool {
        guard let scalar = character.unicodeScalars.first else { return false }
        switch scalar.value {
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
