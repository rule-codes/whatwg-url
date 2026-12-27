import ASCII
import WHATWG_URL_Form_Encoding

extension WHATWG.URL {

    enum PercentEncoding {}
}

extension WHATWG.URL.PercentEncoding {

    static func decode(_ input: String) -> String {
        guard input.utf8.contains(ASCII.Character.Graphic.percentSign) else {
            return input
        }
        return WHATWG.Form_URL_Encoded.PercentEncoding.string(capacity: input.utf8.count) { append in
            decode(input.utf8, append)
        }
    }

    private static func octet(escapedIn bytes: inout String.UTF8View.Iterator) -> UInt8? {
        var ahead = bytes
        guard let high = ahead.next().flatMap(WHATWG.Form_URL_Encoded.PercentEncoding.hexValue),
            let low = ahead.next().flatMap(WHATWG.Form_URL_Encoded.PercentEncoding.hexValue)
        else { return nil }
        bytes = ahead
        return high << 4 | low
    }

    private static func decode(_ bytes: String.UTF8View, _ append: (UInt8) -> Void) {
        var rest = bytes.makeIterator()
        while let byte = rest.next() {
            guard byte == ASCII.Character.Graphic.percentSign,
                let first = octet(escapedIn: &rest)
            else {
                append(byte)
                continue
            }
            var octets = [first]
            var ahead = rest
            while ahead.next() == ASCII.Character.Graphic.percentSign,
                let next = octet(escapedIn: &ahead)
            {
                octets.append(next)
                rest = ahead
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

    static func encode<Bytes: Swift::Collection<UInt8>>(_ bytes: Bytes, using set: EncodeSet) -> String {
        WHATWG.Form_URL_Encoded.PercentEncoding.string { append in
            encode(bytes, using: set, append)
        }
    }

    private static func encode<Bytes: Swift::Collection<UInt8>>(
        _ bytes: Bytes,
        using set: EncodeSet,
        _ append: (UInt8) -> Void
    ) {
        for byte in bytes {
            if set.shouldEncode(byte) {
                WHATWG.Form_URL_Encoded.PercentEncoding.escape(byte, append)
            } else {
                append(byte)
            }
        }
    }
}
