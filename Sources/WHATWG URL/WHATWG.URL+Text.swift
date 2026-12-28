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
        var kept: [Byte] = []
        kept.reserveCapacity(bytes.count)
        for byte in bytes where !Self.isRemoved(byte) {
            kept.append(byte)
        }
        self = try Parser.parse(kept.span, in: context)
    }

    private static func isRemoved(_ byte: Byte) -> Bool {
        byte == ASCII.Code.tab.byte || byte == ASCII.Code.lf.byte || byte == ASCII.Code.cr.byte
    }
}

extension WHATWG.URL {

    public init(_ string: some StringProtocol, base: WHATWG.URL? = nil) throws(Error) {
        let text = String(string)
        let context = ParsingContext(base: base)
        let bytes = text.utf8.lazy.map(Byte.init(bitPattern:))
        guard !bytes.contains(where: Self.isRemoved) else {
            try self.init(ascii: bytes, in: context)
            return
        }
        self = try text.utf8.span.bytes { bytes throws(Error) in try Parser.parse(bytes, in: context) }
    }

    public init?(parsing string: some StringProtocol, base: WHATWG.URL? = nil) {
        do throws(Error) {
            try self.init(string, base: base)
        } catch {
            return nil
        }
    }
}
