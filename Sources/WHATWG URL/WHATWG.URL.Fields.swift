extension WHATWG.URL {

    struct Fields {

        private var rest: Substring?

        private let separator: Character

        init(_ text: Substring, separator: Character) {
            self.rest = text
            self.separator = separator
        }
    }
}

extension WHATWG.URL.Fields: Swift::Sequence, IteratorProtocol {

    mutating func next() -> Substring? {
        guard let text = rest else { return nil }
        guard let end = text.firstIndex(of: separator) else {
            rest = nil
            return text
        }
        rest = text[text.index(after: end)...]
        return text[..<end]
    }
}
