import Testing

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

    @Test
    func `an empty or non-ASCII domain is refused`() {
        #expect(throws: WHATWG.URL.Domain.Error.empty) { try WHATWG.URL.Domain("") }
        #expect(throws: WHATWG.URL.Domain.Error.notASCII("é")) { try WHATWG.URL.Domain("café.example") }
    }
}
