import Byte
public import IETF_RFC_4291

extension IETF.RFC.`4291`.IPv6.Address {

    public init?(whatwgString: String) {
        var input = Substring(whatwgString)

        if input.hasPrefix("[") && input.hasSuffix("]") {
            input = input.dropFirst().dropLast()
        }

        if let percentIndex = input.firstIndex(of: "%") {
            input = input[..<percentIndex]
        }

        guard let colon = input.lastIndex(of: ":"), !Self.hasLeadingZeroInIPv4(input[input.index(after: colon)...])
        else { return nil }

        do throws(Error) {
            try self.init(ascii: input.utf8.lazy.map { Byte(bitPattern: $0) })
        } catch {
            return nil
        }
    }

    private static func hasLeadingZeroInIPv4(_ text: Substring) -> Bool {
        text.contains(".")
            && WHATWG.URL.Fields(text, separator: ".").contains { $0.hasPrefix("0") && $0 != "0" }
    }
}
