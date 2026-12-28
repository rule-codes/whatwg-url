import ASCII
import Byte
import WHATWG_URL_Form_Encoding

extension WHATWG.URL {

    enum PercentEncoding {}
}

extension WHATWG.URL.PercentEncoding {

    static func decode(_ input: String) -> String {
        guard input.utf8.contains(where: { Byte(bitPattern: $0) == ASCII.Code.percentSign.byte }) else {
            return input
        }
        return WHATWG.Form_URL_Encoded.PercentEncoding.string(capacity: input.utf8.count) { append in
            input.utf8.span.bytes { decode($0, append) }
        }
    }

    private static func octet(escapedIn bytes: borrowing Swift::Span<Byte>, at index: Int) -> Byte? {
        guard index + 2 < bytes.count, bytes[index] == ASCII.Code.percentSign.byte,
            let high = ASCII.Hexadecimal.value(bytes[index + 1]),
            let low = ASCII.Hexadecimal.value(bytes[index + 2])
        else { return nil }
        return Byte(bitPattern: high << 4 | low)
    }

    private static func decode(_ bytes: borrowing Swift::Span<Byte>, _ append: (Byte) -> Void) {
        var index = 0
        while index < bytes.count {
            guard let first = octet(escapedIn: bytes, at: index) else {
                append(bytes[index])
                index += 1
                continue
            }
            var octets = [first]
            index += 3
            while let next = octet(escapedIn: bytes, at: index) {
                octets.append(next)
                index += 3
            }
            let isText = String(validating: octets, as: UTF8.self) != nil
            for octet in octets {
                if isText {
                    append(octet)
                } else {
                    WHATWG.Form_URL_Encoded.PercentEncoding.escape(octet, append)
                }
            }
        }
    }
}

extension WHATWG.URL.PercentEncoding {

    static func encode(_ text: String, using set: EncodeSet) -> String {
        text.utf8.span.bytes { encode($0, using: set) }
    }

    static func encode(_ bytes: borrowing Swift::Span<Byte>, using set: EncodeSet) -> String {
        WHATWG.Form_URL_Encoded.PercentEncoding.string { append in
            encode(bytes, using: set, append)
        }
    }

    private static func encode(
        _ bytes: borrowing Swift::Span<Byte>,
        using set: EncodeSet,
        _ append: (Byte) -> Void
    ) {
        for index in bytes.indices {
            let byte = bytes[index]
            if set.shouldEncode(byte) {
                WHATWG.Form_URL_Encoded.PercentEncoding.escape(byte, append)
            } else {
                append(byte)
            }
        }
    }
}
