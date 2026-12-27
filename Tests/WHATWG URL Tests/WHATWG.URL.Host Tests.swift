import Byte
import Testing
import WHATWG_URL

@Suite
struct `WHATWG.URL.Host Tests` {

    @Test(arguments: [
        ("", "", ""),
        ("0x7F.1", "127.0.0.1", "0x7F.1"),
        ("BEEF", "beef", "BEEF"),
        ("fade.cafe", "fade.cafe", "fade.cafe"),
        ("[::1]", "[::1]", "[::1]"),
        ("a b", "invalidDomain(\"a b\")", "forbiddenHostCodePoint(\" \")"),
        ("[::1", "ipv6BracketMismatch", "ipv6BracketMismatch"),
        ("[x]", "invalidIPv6Address(\"[x]\")", "invalidIPv6Address(\"[x]\")"),
    ])
    func `a host is read by the kind of its scheme`(text: String, special: String, other: String) {
        #expect(Self.read(text, in: .special) == special)
        #expect(Self.read(text, in: .nonSpecial) == other)
    }

    private static func read(_ text: String, in context: WHATWG.URL.Host.Context) -> String {
        do throws(WHATWG.URL.Host.Error) {
            return try WHATWG.URL.Host(ascii: [Byte](utf8: text), in: context).description
        } catch {
            return "\(error)"
        }
    }
}
