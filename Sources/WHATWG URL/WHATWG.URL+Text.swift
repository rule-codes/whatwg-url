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
        var text: [UInt8] = []
        text.reserveCapacity(bytes.count)
        for byte in bytes where !Self.isRemoved(byte.bitPattern) {
            text.append(byte.bitPattern)
        }
        self = try Parser.parse(text[...], in: context)
    }

    private static func isRemoved(_ byte: UInt8) -> Bool {
        byte == ASCII.Code.tab.underlying || byte == ASCII.Code.lf.underlying || byte == ASCII.Code.cr.underlying
    }
}

extension WHATWG.URL {

    public init(_ string: some StringProtocol, base: WHATWG.URL? = nil) throws(Error) {
        let text = String(string)
        let context = ParsingContext(base: base)
        self =
            if text.utf8.contains(where: Self.isRemoved) {
                try Parser.parse(ArraySlice(text.utf8.filter { !Self.isRemoved($0) }), in: context)
            } else {
                try Parser.parse(Substring(text).utf8, in: context)
            }
    }

    public init?(parsing string: some StringProtocol, base: WHATWG.URL? = nil) {
        do throws(Error) {
            try self.init(string, base: base)
        } catch {
            return nil
        }
    }
}
