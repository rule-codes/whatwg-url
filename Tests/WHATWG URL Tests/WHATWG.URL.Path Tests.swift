import Byte
import Testing
import WHATWG_URL

@Suite
struct `WHATWG.URL.Path Tests` {

    @Test(arguments: [
        ("", [""]),
        ("a/b/c", ["a", "b", "c"]),
        ("/a//b/", ["a", "", "b", ""]),
        ("a/./b/../c", ["a", "c"]),
        ("../a", ["a"]),
        ("a%2Fb/%2e%2E/c", ["c"]),
        ("a b/é?#", ["a%20b", "%C3%A9%3F%23"]),
    ])
    func `a list is read with its dots resolved`(text: String, segments: [String]) throws {
        #expect(try WHATWG.URL.Path(ascii: [Byte](utf8: text), in: .list) == .list(segments))
    }

    @Test
    func `an opaque path keeps its escapes and encodes controls`() throws {
        #expect(try WHATWG.URL.Path(ascii: [Byte](utf8: "a/../%41\u{1}"), in: .opaque) == .opaque("a/../%41%01"))
    }

    @Test(arguments: [
        (["C:"], false),
        (["c|"], true),
        (["C:", "a"], true),
        (["1:"], true),
        (["C/"], true),
        (["C:x"], true),
        (["é"], true),
    ])
    func `a file path keeps its drive letter when it is shortened`(segments: [String], isShortened: Bool) {
        var path = WHATWG.URL.Path.list(segments)
        let pathResult = path.shorten(scheme: .file)
        #expect(pathResult == isShortened)
        #expect(path == .list(isShortened ? segments.dropLast() : segments))
    }

    @Test
    func `another scheme has no drive letters`() {
        var path = WHATWG.URL.Path.list(["C:"])
        let pathResult = path.shorten(scheme: .http)
        #expect(pathResult)
        #expect(path == .emptyList)
    }

    @Test
    func `an empty list and an opaque path do not change`() {
        var empty = WHATWG.URL.Path.emptyList
        let emptyResult = empty.shorten(scheme: .http)
        #expect(!emptyResult)
        #expect(empty == .emptyList)
        var opaque = WHATWG.URL.Path.opaque("a")
        let opaqueResult = opaque.shorten(scheme: .http)
        #expect(!opaqueResult)
        opaque.append("b")
        #expect(opaque == .opaque("a"))
    }
}
