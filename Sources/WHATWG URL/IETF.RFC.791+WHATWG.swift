import ASCII
public import IETF_RFC_791

extension IETF.RFC.`791`.IPv4.Address {

    public init?(whatwgString: String) {
        var address: UInt32 = 0
        var width: UInt32 = 32
        var last: UInt32?

        for part in WHATWG.URL.Fields(Substring(whatwgString), separator: ".") where !part.isEmpty {
            guard let number = Self.number(part) else { return nil }
            if let octet = last {
                guard octet < 256, width > 8 else { return nil }
                width &-= 8
                address |= octet << width
            }
            last = number
        }

        guard let last, last >> width == 0 else { return nil }
        self.init(rawValue: address | last)
    }

    private static func number(_ text: Substring) -> UInt32? {
        var digits = text
        var radix = 10
        if text.count > 1 && text.hasPrefix("0") {
            digits = text.dropFirst()
            radix = 8
            if digits.hasPrefix("x") || digits.hasPrefix("X") {
                digits = digits.dropFirst()
                radix = 16
            }
        }
        guard digits.utf8.allSatisfy(ASCII.Classification.isHexDigit) else { return nil }
        return UInt32(digits, radix: radix)
    }
}
