import ASCII
import Byte

extension WHATWG.Form_URL_Encoded {

    public struct Pairs: Sendable {

        private var rest: Substring.UTF8View

        public init(_ input: String) {
            rest = Substring(input).utf8
        }
    }
}

extension WHATWG.Form_URL_Encoded.Pairs: Swift::Sequence, IteratorProtocol {

    public mutating func next() -> (String, String)? {
        while !rest.isEmpty {
            let (pair, following) = Self.cut(rest, at: .ampersand)
            rest = following ?? Substring().utf8
            guard !pair.isEmpty else { continue }
            let (name, value) = Self.cut(pair, at: .equalsSign)
            return (Self.decode(name), value.map(Self.decode) ?? "")
        }
        return nil
    }

    private static func cut(
        _ text: Substring.UTF8View,
        at code: ASCII.Code
    ) -> (head: Substring.UTF8View, tail: Substring.UTF8View?) {
        let offset = text.span.bytes { bytes in bytes.indices.first { bytes[$0] == code.byte } }
        guard let offset else { return (text, nil) }
        let end = text.index(text.startIndex, offsetBy: offset)
        return (text[..<end], text[text.index(after: end)...])
    }

    private static func decode(_ text: Substring.UTF8View) -> String {
        WHATWG.Form_URL_Encoded.PercentEncoding.decode(keepingInvalidEscapes: text, space: .plus)
    }
}
