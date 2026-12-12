import ASCII

extension WHATWG {
    @frozen public enum Form_URL_Encoded {}
}

extension WHATWG.Form_URL_Encoded {

    public static func serialize(_ pairs: [(String, String)]) -> String {
        guard !pairs.isEmpty else { return "" }
        var count = pairs.count * 2 - 1
        for (name, value) in pairs {
            count += PercentEncoding.encodedCount(name.utf8, space: .plus)
            count += PercentEncoding.encodedCount(value.utf8, space: .plus)
        }
        return String(unsafeUninitializedCapacity: count) { buffer in
            var offset = 0
            for (index, pair) in pairs.enumerated() {
                if index > 0 {
                    unsafe buffer[offset] = ASCII.Character.Graphic.ampersand
                    offset += 1
                }
                unsafe PercentEncoding.encode(pair.0.utf8, space: .plus, into: buffer, at: &offset)
                unsafe buffer[offset] = ASCII.Character.Graphic.equalsSign
                offset += 1
                unsafe PercentEncoding.encode(pair.1.utf8, space: .plus, into: buffer, at: &offset)
            }
            return offset
        }
    }

    public static func parse(_ input: String) -> [(String, String)] {
        let bytes = input.utf8
        var result: [(String, String)] = []
        var start = bytes.startIndex

        while start < bytes.endIndex {
            let end = bytes[start...].firstIndex(of: ASCII.Character.Graphic.ampersand) ?? bytes.endIndex
            if start < end {
                let pair = bytes[start..<end]
                if let equals = pair.firstIndex(of: ASCII.Character.Graphic.equalsSign) {
                    result.append(
                        (
                            PercentEncoding.decode(keepingInvalidEscapes: pair[..<equals], space: .plus),
                            PercentEncoding.decode(
                                keepingInvalidEscapes: pair[bytes.index(after: equals)...],
                                space: .plus
                            )
                        )
                    )
                } else {
                    result.append((PercentEncoding.decode(keepingInvalidEscapes: pair, space: .plus), ""))
                }
            }
            guard end < bytes.endIndex else { break }
            start = bytes.index(after: end)
        }

        return result
    }
}
