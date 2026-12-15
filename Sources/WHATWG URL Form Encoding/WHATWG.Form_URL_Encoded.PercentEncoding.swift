import ASCII
import Byte

extension WHATWG.Form_URL_Encoded {

    @frozen public enum PercentEncoding {}
}

extension WHATWG.Form_URL_Encoded.PercentEncoding {

    public static func encode(
        _ string: String,
        space: WHATWG.Form_URL_Encoded.SpaceEncoding = .plus
    ) -> String {
        let bytes = string.utf8
        return String(unsafeUninitializedCapacity: encodedCount(bytes, space: space)) { buffer in
            var offset = 0
            unsafe encode(bytes, space: space, into: buffer, at: &offset)
            return offset
        }
    }

    static func encodedCount<Bytes: Swift::Sequence<UInt8>>(
        _ bytes: Bytes,
        space: WHATWG.Form_URL_Encoded.SpaceEncoding
    ) -> Int {
        var count = 0
        for byte in bytes {
            if isUnreserved(byte) || (byte == ASCII.SPACE.sp && space == .plus) {
                count += 1
            } else {
                count += 3
            }
        }
        return count
    }

    static func encode<Bytes: Swift::Sequence<UInt8>>(
        _ bytes: Bytes,
        space: WHATWG.Form_URL_Encoded.SpaceEncoding,
        into buffer: UnsafeMutableBufferPointer<UInt8>,
        at offset: inout Int
    ) {
        for byte in bytes {
            if isUnreserved(byte) {
                unsafe buffer[offset] = byte
                offset += 1
            } else if byte == ASCII.SPACE.sp && space == .plus {
                unsafe buffer[offset] = ASCII.Character.Graphic.plusSign
                offset += 1
            } else {
                unsafe buffer[offset] = ASCII.Character.Graphic.percentSign
                unsafe buffer[offset + 1] = hexDigit(byte >> 4)
                unsafe buffer[offset + 2] = hexDigit(byte & 0x0F)
                offset += 3
            }
        }
    }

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

    private static func hexDigit(_ nibble: UInt8) -> UInt8 {
        guard let code = ASCII.Hexadecimal.code(nibble, case: .upper) else {
            preconditionFailure("A nibble below 16 always has a hexadecimal digit")
        }
        return code.underlying
    }

    private static func hexValue(_ byte: UInt8) -> UInt8? {
        guard ASCII.Classification.isHexDigit(byte) else { return nil }
        return ASCII.Hexadecimal.value(ASCII.Code(unchecked: Byte(bitPattern: byte)))
    }
}

extension WHATWG.Form_URL_Encoded.PercentEncoding {

    public static func decode(
        _ string: String,
        space: WHATWG.Form_URL_Encoded.SpaceEncoding = .plus
    ) throws(Error) -> String {
        let bytes = string.utf8
        var valid = true
        let decoded = String(unsafeUninitializedCapacity: bytes.count) { buffer in
            var offset = 0
            var index = bytes.startIndex
            while index < bytes.endIndex {
                let byte = bytes[index]
                if byte == ASCII.Character.Graphic.plusSign && space == .plus {
                    unsafe buffer[offset] = ASCII.SPACE.sp
                    index = bytes.index(after: index)
                } else if byte == ASCII.Character.Graphic.percentSign {
                    let first = bytes.index(after: index)
                    guard first < bytes.endIndex else {
                        valid = false
                        return 0
                    }
                    let second = bytes.index(after: first)
                    guard second < bytes.endIndex,
                        let high = hexValue(bytes[first]),
                        let low = hexValue(bytes[second])
                    else {
                        valid = false
                        return 0
                    }
                    unsafe buffer[offset] = high << 4 | low
                    index = bytes.index(after: second)
                } else {
                    unsafe buffer[offset] = byte
                    index = bytes.index(after: index)
                }
                offset += 1
            }
            return offset
        }
        guard valid else { throw failure(in: string) }
        return decoded
    }

    private static func failure(in string: String) -> WHATWG.Form_URL_Encoded.PercentEncoding.Error {
        var index = string.startIndex
        while index < string.endIndex {
            if string[index] == "%" {
                let nextIndex = string.index(after: index)
                guard nextIndex < string.endIndex else { return .unexpectedEndOfInput }
                let secondIndex = string.index(after: nextIndex)
                guard secondIndex < string.endIndex else { return .unexpectedEndOfInput }
                let hexString = String(string[nextIndex...secondIndex])
                guard hexString.allSatisfy({ $0.isHexDigit }), UInt8(hexString, radix: 16) != nil else {
                    return .invalidPercentEncoding(
                        position: string.distance(from: string.startIndex, to: index),
                        found: "%" + hexString
                    )
                }
                index = string.index(after: secondIndex)
            } else {
                index = string.index(after: index)
            }
        }
        return .unexpectedEndOfInput
    }

    public static func decodeOrNil(
        _ string: String,
        space: WHATWG.Form_URL_Encoded.SpaceEncoding = .plus
    ) -> String? {
        do throws(Error) {
            return try decode(string, space: space)
        } catch {
            return nil
        }
    }
}

extension WHATWG.Form_URL_Encoded.PercentEncoding {

    public static func decode(
        keepingInvalidEscapes string: String,
        space: WHATWG.Form_URL_Encoded.SpaceEncoding = .plus
    ) -> String {
        decode(keepingInvalidEscapes: string.utf8[...], space: space)
    }

    static func decode(
        keepingInvalidEscapes bytes: Substring.UTF8View,
        space: WHATWG.Form_URL_Encoded.SpaceEncoding
    ) -> String {
        String(unsafeUninitializedCapacity: bytes.count) { buffer in
            var offset = 0
            var index = bytes.startIndex
            while index < bytes.endIndex {
                let byte = bytes[index]
                index = bytes.index(after: index)
                if byte == ASCII.Character.Graphic.plusSign && space == .plus {
                    unsafe buffer[offset] = ASCII.SPACE.sp
                } else if byte == ASCII.Character.Graphic.percentSign,
                    index < bytes.endIndex,
                    bytes.index(after: index) < bytes.endIndex,
                    let high = hexValue(bytes[index]),
                    let low = hexValue(bytes[bytes.index(after: index)])
                {
                    unsafe buffer[offset] = high << 4 | low
                    index = bytes.index(index, offsetBy: 2)
                } else {
                    unsafe buffer[offset] = byte
                }
                offset += 1
            }
            return offset
        }
    }
}
