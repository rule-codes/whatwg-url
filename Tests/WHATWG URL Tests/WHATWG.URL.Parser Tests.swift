import Byte
import Testing

import WHATWG_URL

@Suite
struct `WHATWG.URL.Parser Tests` {

    @Test(arguments: [
        ("http://example.com", "http://example.com/"),
        ("HTTP://EXAMPLE.com:80/A", "http://example.com/A"),
        ("\u{0} http://example.com/a \u{1F}", "http://example.com/a"),
        ("http://example.com:8080\\a", "http://example.com:8080/a"),
        ("foo://host", "foo://host"),
        ("foo://host/", "foo://host/"),
        ("foo://host:7?q", "foo://host:7?q"),
        ("foo://host:7#f", "foo://host:7#f"),
        ("foo://host:x", "invalidPort(\"x\")"),
        ("foo://host:1é", "invalidPort(\"1\u{FFFD}\")"),
        ("foo://host:65536", "invalidPort(\"65536\")"),
        ("foo://host:1\\", "invalidPort(\"1\\\\\")"),
        ("foo:/a/b", "foo:/a/b"),
        ("foo:/", "foo:/"),
        ("foo:a b?c d#e f", "foo:a b?c%20d#e%20f"),
        ("foo:", "foo:"),
        ("http:/example.com", "http://example.com/"),
        ("http:\\\\example.com", "http://example.com/"),
        ("http:////example.com", "http://example.com/"),
        ("http:x", "http://x/"),
        ("http://[::1]:81/", "http://[::1]:81/"),
        ("http://a/b/../../../c/.", "http://a/c/"),
        ("http://a/b/%2E%2e", "http://a/"),
        ("http://a/%2e?q", "http://a/?q"),
        ("", "emptyInput"),
        ("1a:b", "invalidScheme(\"1a:b\")"),
        ("ABC", "invalidScheme(\"abc\")"),
        ("a_b:c", "invalidScheme(\"a\")"),
        (":a", "invalidScheme(\":a\")"),
    ])
    func `an address is read to one exact result`(text: String, result: String) {
        let read: String
        do throws(WHATWG.URL.Error) {
            read = try WHATWG.URL(text).description
        } catch {
            read = "\(error)"
        }
        #expect(read == result)
    }

    @Test(arguments: [
        ("", "http://u:p@host:81/a/b?q"),
        ("c", "http://u:p@host:81/a/c"),
        ("/c", "http://u:p@host:81/c"),
        ("..", "http://u:p@host:81/"),
        ("c?d", "http://u:p@host:81/a/c?d"),
        ("?d", "http://u:p@host:81/a/b?d"),
        ("#g", "http://u:p@host:81/a/b?q#g"),
        ("?#", "http://u:p@host:81/a/b?#"),
        ("a_b:c", "http://u:p@host:81/a/a_b:c"),
        ("1:c", "http://u:p@host:81/a/1:c"),
        ("foo:c", "foo:c"),
    ])
    func `a reference is read against its base`(text: String, result: String) throws {
        let base = try WHATWG.URL("http://u:p@host:81/a/b?q#f")
        #expect(try WHATWG.URL(text, base: base).description == result)
    }

    @Test
    func `a rooted reference to a base without a special scheme has an empty segment`() throws {
        let base = try WHATWG.URL("foo://host/a")
        #expect(try WHATWG.URL("/", base: base).path == .list([""]))
        #expect(try WHATWG.URL("/?q", base: base).description == "foo://host/?q")
        #expect(try WHATWG.URL("/#f", base: base).description == "foo://host/#f")
        #expect(try WHATWG.URL("/b", base: base).description == "foo://host/b")
    }

    @Test
    func `a reference leaves the opaque path of its base as it is`() throws {
        let base = try WHATWG.URL("foo:opaque")
        #expect(try WHATWG.URL("#f", base: base).description == "foo:opaque#f")
        #expect(WHATWG.URL(parsing: "b", base: base) == nil)
    }

    @Test(arguments: [
        ("http://a@b@host/", "a%40b", ""),
        ("http://a@b:c@d:e@host/", "a%40b", "c%40d%3Ae"),
        ("http://:p@host/", "", "p"),
        ("http://@host/", "", ""),
        ("http://a/@host/", "", ""),
        ("http://é:\u{301}@host/", "%C3%A9", "%CC%81"),
        ("http://a%zz@host/", "a%zz", ""),
    ])
    func `everything before the last at sign is the name and the password`(
        text: String,
        username: String,
        password: String
    ) throws {
        let url = try WHATWG.URL(text)
        #expect(url.username == username)
        #expect(url.password == password)
    }

    @Test
    func `a bad host is refused with its reason`() {
        #expect(throws: WHATWG.URL.Error.invalidHost(.ipv6BracketMismatch)) { try WHATWG.URL("http://[::1/a") }
    }

    @Test
    func `text and bytes drop tabs and newlines alike`() throws {
        let text = "ht\ttp://ex\r\nample.com/a\nb"
        #expect(try WHATWG.URL(text).description == "http://example.com/ab")
        #expect(try WHATWG.URL(ascii: [Byte](utf8: text), in: .none).description == "http://example.com/ab")
    }

    @Test
    func `a combining mark after an ASCII character is percent-encoded`() throws {
        #expect(try WHATWG.URL("foo:?e\u{301}#e\u{301}").description == "foo:?e%CC%81#e%CC%81")
    }

    @Test
    func `the query, the fragment and the credentials each encode their own characters`() throws {
        let url = try WHATWG.URL(#"foo:? "<>`/:;=@[\]^|'~# "<>`#/:;=@[\]^|'~"#)
        #expect(url.query == #"%20%22%3C%3E`/:;=@[\]^|'~"#)
        #expect(url.fragment == #"%20%22%3C%3E%60#/:;=@[\]^|'~"#)
        let user = try WHATWG.URL(#"foo://"<>`;=@[\]^|'~@host/"#).username
        #expect(user == "%22%3C%3E%60%3B%3D%40%5B%5C%5D%5E%7C'~")
    }

    @Test(arguments: [
        ("%41%c3%a9", "%41%c3%a9"),
        ("a%2fc", "a%2fc"),
        ("%", "%"),
        ("a%zzb", "a%zzb"),
        ("a b", "a%20b"),
        ("é", "%C3%A9"),
        ("\"<>^`{}|", "%22%3C%3E%5E%60%7B%7D|"),
    ])
    func `a path segment keeps its escapes and encodes what the standard names`(text: String, segment: String) throws {
        #expect(try WHATWG.URL("http://a/" + text).path == .list([segment]))
    }

    @Test(arguments: [
        ("foo:/.//a", "foo:/.//a"),
        ("foo:/a/..//b", "foo:/.//b"),
        ("foo:a ?q", "foo:a%20?q"),
        ("foo:a  #f", "foo:a %20#f"),
        ("file:c|/a/../..", "file:///c:/"),
        ("file://localhost/a", "file:///a"),
        ("file:\\\\host\\a", "file://host/a"),
    ])
    func `an address is written so that it reads back as itself`(text: String, result: String) throws {
        let url = try WHATWG.URL(text)
        #expect(url.description == result)
        #expect(try WHATWG.URL(result) == url)
    }
}
