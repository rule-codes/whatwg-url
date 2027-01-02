import Testing
import Unicode_IDNA

@testable import WHATWG_URL

@Suite
struct `WHATWG.URL.Domain Tests` {

    @Test
    func `a domain lowercases its ASCII letters`() throws {
        #expect(try WHATWG.URL.Domain("Example.COM").rawValue == "example.com")
    }

    @Test
    func `a special URL's host is lowercased`() throws {
        let url = try WHATWG.URL("https://EXAMPLE.com/")
        #expect(url.host?.description == "example.com")
    }

    @Test
    func `a label outside RFC 1123 is still a domain`() throws {
        #expect(try WHATWG.URL.Domain("my_host.example").rawValue == "my_host.example")
    }

    @Test(arguments: ["exa mple.com", "exa%mple.com", "exa|mple.com", "exa^mple.com"])
    func `a forbidden domain code point is refused`(text: String) {
        #expect(throws: WHATWG.URL.Domain.Error.self) {
            try WHATWG.URL.Domain(text)
        }
    }

    @Test(arguments: [
        ("café.example", "xn--caf-dma.example"),
        ("ＥＸＡＭＰＬＥ。com", "example.com"),
        ("☕.example", "xn--53h.example"),
        ("XN--A", "xn--a"),
    ])
    func `a domain is written in its ASCII form`(text: String, name: String) throws {
        #expect(try WHATWG.URL.Domain(text).rawValue == name)
    }

    @Test(
        arguments: [
            ("", .empty),
            ("\u{AD}", .empty),
            ("xn--a.ß", .invalidName(.disallowed("\u{80}"))),
            ("é\u{A0}", .forbiddenDomainCodePoint(" ")),
        ] as [(String, WHATWG.URL.Domain.Error)]
    )
    func `a domain without an ASCII form is refused with its reason`(text: String, error: WHATWG.URL.Domain.Error) {
        #expect(throws: error) { try WHATWG.URL.Domain(text) }
    }

    @Test
    func `a domain that ends in a number after its conversion is an address`() throws {
        #expect(try WHATWG.URL("http://１２７.1/").host?.description == "127.0.0.1")
    }
}
