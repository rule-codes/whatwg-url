import ASCII
import Byte
public import IETF_RFC_791

extension IETF.RFC.`791`.IPv4.Address {

    static func ends(inNumber text: String) -> Bool {
        var parts = WHATWG.URL.Fields(Substring(text), separator: ".").map { $0 }
        if parts.count > 1 && parts.last?.isEmpty == true {
            parts.removeLast()
        }
        guard let last = parts.last, !last.isEmpty else { return false }
        if last.hasPrefix("0x") || last.hasPrefix("0X") {
            return last.utf8.dropFirst(2).allSatisfy({ ASCII.Classification.isHexDigit(Byte(bitPattern: $0)) })
        }
        return last.utf8.allSatisfy({ ASCII.Classification.isDigit(Byte(bitPattern: $0)) })
    }

    public init?(whatwgString: String) {
        var address: UInt32 = 0
        var width: UInt32 = 32
        var last: UInt32?

        var parts = WHATWG.URL.Fields(Substring(whatwgString), separator: ".").map { $0 }
        if parts.count > 1 && parts.last?.isEmpty == true {
            parts.removeLast()
        }

        for part in parts {
            guard !part.isEmpty else { return nil }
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
        guard digits.utf8.allSatisfy({ ASCII.Classification.isHexDigit(Byte(bitPattern: $0)) }) else { return nil }
        if digits.isEmpty && radix == 16 { return 0 }
        return UInt32(digits, radix: radix)
    }
}
