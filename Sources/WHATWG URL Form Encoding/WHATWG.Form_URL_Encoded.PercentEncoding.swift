import ASCII
public import Byte

extension WHATWG.Form_URL_Encoded {

    public enum PercentEncoding {}
}

extension WHATWG.Form_URL_Encoded.PercentEncoding {

    @inline(always)
    package static func string(_ write: ((Byte) -> Void) -> Void) -> String {
        var count = 0
        write { _ in count &+= 1 }
        return string(capacity: count, write)
    }

    @inline(always)
    package static func string(capacity: Int, _ write: ((Byte) -> Void) -> Void) -> String {
        String(unsafeUninitializedCapacity: capacity) { buffer in
            var count = 0
            write { byte in
                if count < buffer.count {
                    unsafe buffer[count] = byte.bitPattern
                    count += 1
                }
            }
            return count
        }
    }

    @inline(__always)
    package static func escape(_ byte: Byte, _ append: (Byte) -> Void) {
        let digits = ASCII.Hexadecimal.codes(byte)
        append(ASCII.Code.percentSign.byte)
        append(digits.high.byte)
        append(digits.low.byte)
    }
}

extension WHATWG.Form_URL_Encoded.PercentEncoding {

    public static func encode(
        _ string: String,
        space: WHATWG.Form_URL_Encoded.SpaceEncoding = .plus
    ) -> String {
        Self.string { append in
            string.utf8.span.bytes { encode($0, space: space, append) }
        }
    }

    @inline(always)
    static func encode(
        _ bytes: borrowing Swift::Span<Byte>,
        space: WHATWG.Form_URL_Encoded.SpaceEncoding,
        _ append: (Byte) -> Void
    ) {
        for index in bytes.indices {
            let byte = bytes[index]
            if isUnreserved(byte) {
                append(byte)
            } else if byte == ASCII.Code.sp.byte && space == .plus {
                append(ASCII.Code.plusSign.byte)
            } else {
                escape(byte, append)
            }
        }
    }

    @inline(always)
    private static func isUnreserved(_ byte: Byte) -> Bool {
        switch byte {
        case ASCII.Code.asterisk.byte,
            ASCII.Code.hyphen.byte,
            ASCII.Code.period.byte,
            ASCII.Code.underline.byte:
            return true

        default:
            return ASCII.Classification.isAlphanumeric(byte)
        }
    }
}

extension WHATWG.Form_URL_Encoded.PercentEncoding {

    public static func decode(
        _ string: String,
        space: WHATWG.Form_URL_Encoded.SpaceEncoding = .plus
    ) throws(Error) -> String {
        var isValid = true
        let decoded = Self.string(capacity: string.utf8.count) { append in
            isValid = string.utf8.span.bytes { decode($0, space: space, append) }
        }
        guard isValid else { throw failure(in: string) }
        return decoded
    }

    @inline(always)
    private static func decode(
        _ bytes: borrowing Swift::Span<Byte>,
        space: WHATWG.Form_URL_Encoded.SpaceEncoding,
        _ append: (Byte) -> Void
    ) -> Bool {
        var isValid = true
        var index = 0
        while index < bytes.count {
            let byte = bytes[index]
            if byte == ASCII.Code.plusSign.byte && space == .plus {
                append(ASCII.Code.sp.byte)
            } else if byte != ASCII.Code.percentSign.byte {
                append(byte)
            } else if index + 1 < bytes.count, let high = ASCII.Hexadecimal.value(bytes[index + 1]),
                index + 2 < bytes.count, let low = ASCII.Hexadecimal.value(bytes[index + 2])
            {
                append(Byte(bitPattern: high << 4 | low))
                index += 2
            } else {
                append(byte)
                isValid = false
            }
            index += 1
        }
        return isValid
    }

    private static func failure(in string: String) -> WHATWG.Form_URL_Encoded.PercentEncoding.Error {
        var rest = Substring(string)
        var position = 0
        while let character = rest.popFirst() {
            if character == "%" {
                let digits = rest.prefix(2)
                guard digits.count == 2 else { return .unexpectedEndOfInput }
                guard digits.utf8.allSatisfy({ ASCII.Classification.isHexDigit(Byte(bitPattern: $0)) }) else {
                    return .invalidPercentEncoding(position: position, found: "%" + digits)
                }
                rest = rest.dropFirst(2)
                position += 2
            }
            position += 1
        }
        return .unexpectedEndOfInput
    }
}

extension WHATWG.Form_URL_Encoded.PercentEncoding {

    public static func decode(
        keepingInvalidEscapes string: String,
        space: WHATWG.Form_URL_Encoded.SpaceEncoding = .plus
    ) -> String {
        decode(keepingInvalidEscapes: Substring(string).utf8, space: space)
    }

    static func decode(
        keepingInvalidEscapes bytes: Substring.UTF8View,
        space: WHATWG.Form_URL_Encoded.SpaceEncoding
    ) -> String {
        string(capacity: bytes.count) { append in
            _ = bytes.span.bytes { decode($0, space: space, append) }
        }
    }
}
