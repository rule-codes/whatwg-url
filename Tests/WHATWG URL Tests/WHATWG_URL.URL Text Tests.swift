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

        @Test(arguments: [
            "data://test:test/,X", "http://example.com:80a/", "foo://host:x", "foo://host:1\\",
        ])
        func `a port that holds more than digits is failure`(text: String) {
            #expect(throws: WHATWG.URL.Error.self) { try WHATWG.URL(text) }
        }

        @Test(arguments: [
            "http://example.com:8080\\a", "foo://host:/p", "foo://host:8080?q", "foo://host:8080#f",
        ])
        func `a port ends at a delimiter`(text: String) {
            #expect(throws: Never.self) { try WHATWG.URL(text) }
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

    @Test
    func `credentials are percent-encoded`() throws {
        let url = try WHATWG.URL("https://a b:p|q@example.com/")
        #expect(url.username == "a%20b")
        #expect(url.password == "p%7Cq")
    }

    @Test
    func `an escaped multibyte character is decoded and a byte that is not UTF-8 stays escaped`() throws {
        #expect(try WHATWG.URL("https://example.com/%C3%A9").path == .list(["é"]))
        #expect(try WHATWG.URL("https://example.com/%ff").path == .list(["%FF"]))
    }

    @Test
    func `an address without a scheme or a base is rejected with its text`() {
        #expect(throws: WHATWG.URL.Error.invalidScheme("1abc")) { try WHATWG.URL("1abc") }
    }

    @Test
    func `a scheme is read from bytes that are not contiguous`() throws {
        let bytes = [Byte](utf8: "Git+SSH-v1.0")
        let scheme = try WHATWG.URL.Scheme(ascii: AnyCollection(bytes))
        #expect(scheme.value == "git+ssh-v1.0")
    }

    @Test
    func `an empty segment does not open a path read from bytes twice`() throws {
        let path = try WHATWG.URL.Path(ascii: [Byte](utf8: "/a//b"), in: .list)
        #expect(path == .list(["", "a", "b"]))
    }

    @Test
    func `a file path keeps a drive letter written with a vertical line`() {
        var path = WHATWG.URL.Path.list(["C|"])
        let shortened = path.shorten(scheme: .file)
        #expect(!shortened)
    }

    @Test
    func `a reference and an href are written as their text`() throws {
        #expect(String(describing: WHATWG.URL.Reference("../a")) == "../a")
        let href = try WHATWG.URL.Href("https://example.com/a")
        #expect(String(describing: href) == "https://example.com/a")
    }
}

extension `WHATWG.URL Tests`.Text {
    @Test(arguments: [0x80, 0xFF] as [UInt8])
    func `a scheme read from bytes refuses a non-ASCII octet`(octet: UInt8) {
        let scalar = Character(UnicodeScalar(octet))
        #expect(throws: WHATWG.URL.Scheme.Error.mustStartWithAlpha(scalar)) {
            try WHATWG.URL.Scheme(ascii: [Byte(bitPattern: octet)] + [Byte](utf8: "http"))
        }
        #expect(throws: WHATWG.URL.Scheme.Error.invalidCharacter(scalar)) {
            try WHATWG.URL.Scheme(ascii: [Byte](utf8: "ht") + [Byte(bitPattern: octet)] + [Byte](utf8: "tp"))
        }
    }

    @Test(arguments: [0x80, 0xFF] as [UInt8])
    func `a non-ASCII octet at the start of a URL is failure without a base and a relative path with one`(
        octet: UInt8
    ) throws {
        let bytes = [Byte(bitPattern: octet)] + [Byte](utf8: "tp:x")
        #expect(throws: WHATWG.URL.Error.invalidScheme("\u{FFFD}tp:x")) {
            try WHATWG.URL(ascii: bytes, in: .none)
        }
        let base = try WHATWG.URL("https://example.com/a/b")
        let resolved = try WHATWG.URL(ascii: bytes, in: WHATWG.URL.ParsingContext(base: base))
        #expect(resolved.path == .list(["a", "\u{FFFD}tp:x"]))
    }

    @Test(arguments: [0x80, 0xFF] as [UInt8])
    func `a non-ASCII octet in a scheme is failure without a base and a relative path with one`(
        octet: UInt8
    ) throws {
        let bytes = [Byte](utf8: "ht") + [Byte(bitPattern: octet)] + [Byte](utf8: "tp:x")
        #expect(throws: WHATWG.URL.Error.self) { try WHATWG.URL(ascii: bytes, in: .none) }
        let base = try WHATWG.URL("https://example.com/a/b")
        let resolved = try WHATWG.URL(ascii: bytes, in: WHATWG.URL.ParsingContext(base: base))
        #expect(resolved.path == .list(["a", "ht\u{FFFD}tp:x"]))
    }

    @Test(arguments: [0x80, 0xFF] as [UInt8])
    func `a non-ASCII octet in a port is failure, with a base or without`(octet: UInt8) throws {
        let bytes = [Byte](utf8: "http://example.com:80") + [Byte(bitPattern: octet)]
        let base = try WHATWG.URL("https://example.com/a/b")
        for context in [WHATWG.URL.ParsingContext.none, .init(base: base)] {
            #expect(throws: WHATWG.URL.Error.invalidPort("80\u{FFFD}")) {
                try WHATWG.URL(ascii: bytes, in: context)
            }
        }
    }

    @Test
    func `text beyond ASCII is read as UTF-8 in the path, query, fragment and credentials`() throws {
        let url = try WHATWG.URL("https://é@example.com/é?é#é")
        #expect(url.username == "%C3%A9")
        #expect(url.path == .list(["é"]))
        #expect(url.query == "%C3%A9")
        #expect(url.fragment == "%C3%A9")
    }
}
