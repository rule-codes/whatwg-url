import Byte
import IETF_RFC_3986
import IETF_RFC_791
import Testing

@testable import WHATWG_URL

extension `WHATWG.URL Tests` {
    @Suite
    struct Text {

        @Test
        func `a scheme renders as its lowercased value`() throws {
            let scheme = try WHATWG.URL.Scheme("HTTPS")
            #expect(scheme.description == "https")
            #expect(try WHATWG.URL.Scheme(ascii: [Byte](utf8: "https")) == scheme)
        }

        @Test
        func `a domain host renders as its name`() throws {
            let host = WHATWG.URL.Host.domain(try WHATWG.URL.Domain("example.com"))
            #expect(host.description == "example.com")
        }

        @Test
        func `an IPv4 host renders as dotted decimal`() throws {
            let host = WHATWG.URL.Host.ipv4(try IETF.RFC.`791`.IPv4.Address("192.168.1.1"))
            #expect(host.description == "192.168.1.1")
        }

        @Test
        func `an IPv6 host renders bracketed in RFC 5952 canonical form`() throws {
            let loopback = try WHATWG.URL("http://[::1]/")
            #expect(loopback.host?.description == "[::1]")

            let documentation = try WHATWG.URL("http://[2001:db8::1]/")
            #expect(documentation.host?.description == "[2001:db8::1]")
        }

        @Test
        func `a list path renders with a leading solidus per segment`() throws {
            #expect(
                WHATWG.URL.Path.list(["path", "to", "resource"]).description
                    == "/path/to/resource"
            )
            #expect(WHATWG.URL.Path.emptyList.description.isEmpty)
            #expect(WHATWG.URL.Path.opaque("opaque-data").description == "opaque-data")
        }

        @Test
        func `a URL round-trips through its href`() throws {
            let url = WHATWG.URL(
                scheme: .https,
                host: .domain(try WHATWG.URL.Domain("example.com")),
                port: 8443,
                path: .list(["p"]),
                query: "k=v",
                fragment: "f"
            )
            #expect(url.href.value == "https://example.com:8443/p?k=v#f")

            let reparsed = try WHATWG.URL(url.href.value)
            #expect(reparsed.href == url.href)
        }

        @Test
        func `a relative reference resolves against its base`() throws {
            let base = try WHATWG.URL("https://example.com/a/b")
            let resolved = try WHATWG.URL("/other", base: base)
            #expect(resolved.href.value == "https://example.com/other")
        }

        @Test
        func `an href reads back from its own text`() throws {
            let href = WHATWG.URL(
                scheme: .https,
                host: .domain(try WHATWG.URL.Domain("example.com")),
                path: .list(["a", "b"])
            ).href
            #expect(href.value == "https://example.com/a/b")
            #expect(try WHATWG.URL.Href(href.value) == href)
        }

        @Test
        func `a URL reads back from its own bytes`() throws {
            let url = WHATWG.URL(
                scheme: .https,
                host: .domain(try WHATWG.URL.Domain("example.com")),
                port: 8443,
                path: .list(["p"]),
                query: "k=v",
                fragment: "f"
            )
            let reparsed = try WHATWG.URL(ascii: [Byte](utf8: url.description), in: .none)
            #expect(reparsed.href == url.href)
        }

        @Test
        func `a URL read from bytes resolves against the context base`() throws {
            let base = try WHATWG.URL("https://example.com/a/b")
            let resolved = try WHATWG.URL(
                ascii: [Byte](utf8: "/other"),
                in: WHATWG.URL.ParsingContext(base: base)
            )
            #expect(resolved.href.value == "https://example.com/other")
        }

        @Test
        func `a host read from bytes follows the scheme context`() throws {
            let bytes = [Byte](utf8: "example.com")
            #expect(
                try WHATWG.URL.Host(ascii: bytes, in: .special)
                    == .domain(try WHATWG.URL.Domain("example.com"))
            )
            #expect(try WHATWG.URL.Host(ascii: bytes, in: .nonSpecial) == .opaque("example.com"))
        }

        @Test
        func `an IPv6 host read from bytes renders back in canonical form`() throws {
            #expect(
                try WHATWG.URL.Host(ascii: [Byte](utf8: "[::1]"), in: .special).description
                    == "[::1]"
            )
            #expect(
                try WHATWG.URL.Host(ascii: [Byte](utf8: "[2001:db8::1]"), in: .special)
                    .description == "[2001:db8::1]"
            )
        }

        @Test
        func `a path read from bytes follows the path context`() throws {
            #expect(
                try WHATWG.URL.Path(ascii: [Byte](utf8: "a/b/c"), in: .list)
                    == .list(["a", "b", "c"])
            )
            #expect(
                try WHATWG.URL.Path(ascii: [Byte](utf8: "opaque-data"), in: .opaque)
                    == .opaque("opaque-data")
            )
        }
    }
}

extension `WHATWG.URL Tests`.Text {
    @Test
    func `an empty path segment is kept, so a trailing solidus stays and a relative address resolves under it`() throws {
        let base = try #require(WHATWG.URL(parsing: "https://example.com/en/"))
        #expect(base.description == "https://example.com/en/")
        #expect(WHATWG.URL(parsing: "big.png", base: base)?.description == "https://example.com/en/big.png")
        #expect(WHATWG.URL(parsing: "https://example.com/a//b")?.description == "https://example.com/a//b")
        #expect(WHATWG.URL(parsing: "https://example.com/a/..")?.description == "https://example.com/")
        #expect(WHATWG.URL(parsing: "https://example.com/a/.")?.description == "https://example.com/a/")
    }

    @Test
    func `a special address without a path has the root path, and one without a special scheme has none`() throws {
        #expect(WHATWG.URL(parsing: "https://example.com")?.description == "https://example.com/")
        #expect(WHATWG.URL(parsing: "https://example.com?q")?.description == "https://example.com/?q")
        #expect(WHATWG.URL(parsing: "foo://host")?.description == "foo://host")
        #expect(WHATWG.URL(parsing: "foo://host?q#f")?.description == "foo://host?q#f")
    }

    @Test
    func `a scheme with a non-ASCII octet is rejected`() {
        #expect(throws: (any Swift.Error).self) { try WHATWG.URL.Scheme("\u{FF}http") }
        #expect(throws: (any Swift.Error).self) { try WHATWG.URL.Scheme("ht\u{80}tp") }
    }
}
