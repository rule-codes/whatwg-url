import Testing
import WHATWG_URL

@Suite
struct `WHATWG.URL.API Tests` {

    @Test
    func `each part is read as the URL API gives it`() throws {
        let api = try WHATWG.URL("https://u:p@example.com:81/a?q#f").api
        #expect(api.href == "https://u:p@example.com:81/a?q#f")
        #expect(api.origin == "https://example.com:81")
        #expect(api.protocol == "https:")
        #expect(api.username == "u")
        #expect(api.password == "p")
        #expect(api.host == "example.com:81")
        #expect(api.hostname == "example.com")
        #expect(api.port == "81")
        #expect(api.pathname == "/a")
        #expect(api.search == "?q")
        #expect(api.hash == "#f")
    }

    @Test
    func `an empty query or fragment reads as nothing and is removed by an empty value`() throws {
        var url = try WHATWG.URL("https://example.com/?#")
        #expect(url.api.search.isEmpty)
        #expect(url.api.hash.isEmpty)
        #expect(url.description == "https://example.com/?#")
        url.api.search = ""
        url.api.hash = ""
        #expect(url.description == "https://example.com/")
    }

    @Test
    func `a host is kept when the port after it is refused`() throws {
        var url = try WHATWG.URL("https://example.com/")
        url.api.host = "example.org:65536"
        #expect(url.description == "https://example.org/")
    }

    @Test
    func `a value that the standard refuses changes nothing`() throws {
        var url = try WHATWG.URL("https://example.com/a")
        url.api.protocol = "foo"
        url.api.host = "a b"
        url.api.hostname = "example.org:80"
        url.api.port = "x"
        #expect(url.description == "https://example.com/a")
    }

    @Test
    func `only the first mark before a query or a fragment is dropped`() throws {
        var url = try WHATWG.URL("https://example.com/")
        url.api.search = "?\u{301}"
        url.api.hash = "##"
        #expect(url.query == "%CC%81")
        #expect(url.fragment == "#")
    }
}
