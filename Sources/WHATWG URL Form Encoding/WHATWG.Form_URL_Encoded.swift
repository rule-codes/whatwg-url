import ASCII

extension WHATWG {
    public enum Form_URL_Encoded {}
}

extension WHATWG.Form_URL_Encoded {

    public static func serialize(_ pairs: [(String, String)]) -> String {
        PercentEncoding.string { append in
            serialize(pairs, append)
        }
    }

    @inline(always)
    private static func serialize(_ pairs: [(String, String)], _ append: (UInt8) -> Void) {
        var isFirst = true
        for (name, value) in pairs {
            if !isFirst {
                append(ASCII.Character.Graphic.ampersand)
            }
            isFirst = false
            PercentEncoding.encode(name.utf8.span, space: .plus, append)
            append(ASCII.Character.Graphic.equalsSign)
            PercentEncoding.encode(value.utf8.span, space: .plus, append)
        }
    }

    public static func parse(_ input: String) -> [(String, String)] {
        Array(Pairs(input))
    }
}
