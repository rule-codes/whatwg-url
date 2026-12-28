import ASCII
import Byte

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
    private static func serialize(_ pairs: [(String, String)], _ append: (Byte) -> Void) {
        var isFirst = true
        for (name, value) in pairs {
            if !isFirst {
                append(ASCII.Code.ampersand.byte)
            }
            isFirst = false
            name.utf8.span.bytes { PercentEncoding.encode($0, space: .plus, append) }
            append(ASCII.Code.equalsSign.byte)
            value.utf8.span.bytes { PercentEncoding.encode($0, space: .plus, append) }
        }
    }

    public static func parse(_ input: String) -> [(String, String)] {
        Array(Pairs(input))
    }
}
