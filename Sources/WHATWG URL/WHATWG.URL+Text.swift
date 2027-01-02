import ASCII
public import Byte
import IETF_RFC_3986

extension WHATWG.URL: CustomStringConvertible {

    public var description: String {

        var output = scheme.value + ":"

        if let host {
            output += "//"

            if !username.isEmpty || !password.isEmpty {
                output += username
                if !password.isEmpty {
                    output += ":" + password
                }
                output += "@"
            }

            output += host.description

            if let port, Scheme.defaultPort(for: scheme) != port {
                output += ":" + String(port.value)
            }
        }

        if host == nil, case .list(let segments) = path, segments.count > 1, segments.first?.isEmpty == true {
            output += "/."
        }

        output += path.description

        if let query {
            output += "?" + query
        }

        if let fragment {
            output += "#" + fragment
        }

        return output
    }
}

extension WHATWG.URL {

    @specialized(where Bytes == [Byte])
    public init<Bytes: Swift::Collection>(
        ascii bytes: Bytes,
        in context: ParsingContext
    ) throws(Error) where Bytes.Element == Byte {
        let stored = bytes.withContiguousStorageIfAvailable { Parser.text(unsafe $0.span) }
        try self.init(stored ?? Parser.text([Byte](bytes).span), in: context)
    }

    private init(_ text: String, in context: ParsingContext) throws(Error) {
        let text = Self.withoutTabsAndNewlines(text)
        self = try text.utf8.span.bytes { bytes throws(Error) in try Parser.parse(bytes, in: context) }
    }

    static func withoutTabsAndNewlines(_ text: String) -> String {
        guard text.utf8.contains(where: { isRemoved(Byte(bitPattern: $0)) }) else { return text }
        return String(decoding: text.utf8.filter { !isRemoved(Byte(bitPattern: $0)) }, as: UTF8.self)
    }

    private static func isRemoved(_ byte: Byte) -> Bool {
        byte == ASCII.Code.tab.byte || byte == ASCII.Code.lf.byte || byte == ASCII.Code.cr.byte
    }
}

extension WHATWG.URL {

    public init(_ string: some StringProtocol, base: WHATWG.URL? = nil) throws(Error) {
        try self.init(String(string), in: ParsingContext(base: base))
    }

    public init?(parsing string: some StringProtocol, base: WHATWG.URL? = nil) {
        do throws(Error) {
            try self.init(string, base: base)
        } catch {
            return nil
        }
    }
}
