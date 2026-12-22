import WHATWG_URL_Form_Encoding

extension WHATWG.URL.Search {

    @frozen public struct Params {
        private var pairs: [(String, String)]

        public init() {
            self.pairs = []
        }
    }
}

extension WHATWG.URL.Search.Params {

    public init(_ query: some StringProtocol) {
        let cleaned = query.hasPrefix("?") ? String(query.dropFirst()) : String(query)
        self.pairs = WHATWG.Form_URL_Encoded.parse(cleaned)
    }
}

extension WHATWG.URL.Search.Params {

    public mutating func append(_ name: String, _ value: String) {
        pairs.append((name, value))
    }

    public mutating func delete(_ name: some StringProtocol) {
        pairs.removeAll { $0.0 == name }
    }

    public func get(_ name: some StringProtocol) -> String? {
        return pairs.first { $0.0 == name }?.1
    }

    public func getAll(_ name: some StringProtocol) -> [String] {
        return pairs.filter { $0.0 == name }.map { $0.1 }
    }

    public mutating func set(_ name: String, _ value: String) {

        pairs.removeAll { $0.0 == name }

        pairs.append((name, value))
    }
}

extension WHATWG.URL.Search.Params: CustomStringConvertible {
    public var description: String {
        return WHATWG.Form_URL_Encoded.serialize(pairs)
    }
}
