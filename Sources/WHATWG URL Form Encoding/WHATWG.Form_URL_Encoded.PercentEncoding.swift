import ASCII

extension WHATWG.Form_URL_Encoded {

    public enum PercentEncoding {}
}

extension WHATWG.Form_URL_Encoded.PercentEncoding {

    @inline(always)
    package static func string(_ write: ((UInt8) -> Void) -> Void) -> String {
        var count = 0
        write { _ in count &+= 1 }
        return string(capacity: count, write)
    }

    @inline(always)
    package static func string(capacity: Int, _ write: ((UInt8) -> Void) -> Void) -> String {
        String(unsafeUninitializedCapacity: capacity) { buffer in
            var count = 0
            write { byte in
                if count < buffer.count {
                    unsafe buffer[count] = byte
                    count += 1
                }
            }
            return count
        }
    }

    @inline(__always)
    package static func escape(_ byte: UInt8, _ append: (UInt8) -> Void) {
        let digits = ASCII.Hexadecimal.codes(byte)
        append(ASCII.Character.Graphic.percentSign)
        append(digits.high.underlying)
        append(digits.low.underlying)
    }

    @inline(__always)
    package static func hexValue(_ byte: UInt8) -> UInt8? {
        byte < 0x80 ? ASCII.Hexadecimal.value(ASCII.Code(byte)) : nil
    }
}

extension WHATWG.Form_URL_Encoded.PercentEncoding {

    public static func encode(
        _ string: String,
        space: WHATWG.Form_URL_Encoded.SpaceEncoding = .plus
    ) -> String {
        Self.string { append in
            encode(string.utf8.span, space: space, append)
        }
    }

    @inline(always)
    static func encode(
        _ bytes: borrowing Swift::Span<UInt8>,
        space: WHATWG.Form_URL_Encoded.SpaceEncoding,
        _ append: (UInt8) -> Void
    ) {
        for index in bytes.indices {
            let byte = bytes[index]
            if isUnreserved(byte) {
                append(byte)
            } else if byte == ASCII.SPACE.sp && space == .plus {
                append(ASCII.Character.Graphic.plusSign)
            } else {
                escape(byte, append)
            }
        }
    }

    @inline(always)
    private static func isUnreserved(_ byte: UInt8) -> Bool {
        switch byte {
        case ASCII.Character.Graphic.asterisk,
            ASCII.Character.Graphic.hyphen,
            ASCII.Character.Graphic.period,
            ASCII.Character.Graphic.underline:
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
            isValid = decode(string.utf8.span, space: space, append)
        }
        guard isValid else { throw failure(in: string) }
        return decoded
    }

    @inline(always)
    private static func decode(
        _ bytes: borrowing Swift::Span<UInt8>,
        space: WHATWG.Form_URL_Encoded.SpaceEncoding,
        _ append: (UInt8) -> Void
    ) -> Bool {
        var isValid = true
        var index = 0
        while index < bytes.count {
            let byte = bytes[index]
            if byte == ASCII.Character.Graphic.plusSign && space == .plus {
                append(ASCII.SPACE.sp)
            } else if byte != ASCII.Character.Graphic.percentSign {
                append(byte)
            } else if index + 1 < bytes.count, let high = hexValue(bytes[index + 1]),
                index + 2 < bytes.count, let low = hexValue(bytes[index + 2])
            {
                append(high << 4 | low)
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
                guard digits.utf8.allSatisfy(ASCII.Classification.isHexDigit) else {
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
            _ = decode(bytes.span, space: space, append)
        }
    }
}
