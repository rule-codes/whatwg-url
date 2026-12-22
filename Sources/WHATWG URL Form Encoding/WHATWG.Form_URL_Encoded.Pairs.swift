import ASCII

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
            let end = rest.firstIndex(of: ASCII.Character.Graphic.ampersand) ?? rest.endIndex
            let pair = rest[..<end]
            rest = end < rest.endIndex ? rest[rest.index(after: end)...] : rest[end...]
            guard !pair.isEmpty else { continue }
            guard let equals = pair.firstIndex(of: ASCII.Character.Graphic.equalsSign) else {
                return (WHATWG.Form_URL_Encoded.PercentEncoding.decode(keepingInvalidEscapes: pair, space: .plus), "")
            }
            return (
                WHATWG.Form_URL_Encoded.PercentEncoding.decode(keepingInvalidEscapes: pair[..<equals], space: .plus),
                WHATWG.Form_URL_Encoded.PercentEncoding.decode(keepingInvalidEscapes: pair[pair.index(after: equals)...], space: .plus)
            )
        }
        return nil
    }
}
