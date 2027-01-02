import Byte
import Foundation
import IETF_RFC_3986
import IETF_RFC_8259
import Testing
import WHATWG_URL

@Suite
struct `Web Platform Tests` {
    static let repository = "https://github.com/web-platform-tests/wpt"
    static let commit = "4ad746aa56904f76f7ae069c404c66de1e30564d"
    static let folder = "url/resources"
    static let licence = "BSD-3-Clause, a copy in Fixtures/web-platform-tests/LICENSE.md"

    struct Case {
        let id: String
        let passes: Bool
    }

    static func fixture(_ name: String) throws -> IETF.RFC.`8259`.Value {
        let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("Fixtures/web-platform-tests/\(name)")
        return try IETF.RFC.`8259`.Decode.parse(Data(contentsOf: file).map { Byte(bitPattern: $0) })
    }

    static func objects(_ name: String) throws -> [IETF.RFC.`8259`.Value] {
        try #require(fixture(name).array).filter { $0.object != nil }
    }

    static func listed(_ file: String) throws -> [String] {
        try #require(fixture("differences.json").array)
            .filter { $0["file"]?.string == file }
            .flatMap { try #require($0["cases"]?.array).compactMap(\.string) }
    }

    static func check(_ file: String, count: Int, _ cases: [Case]) throws {
        let listed = try listed(file)
        let differing = Set(cases.filter { !$0.passes }.map(\.id))
        #expect(cases.count == count)
        #expect(listed.count == Set(listed).count, "a case is listed twice")
        #expect(differing.subtracting(listed).sorted() == [], "cases that differ and are not listed")
        #expect(Set(listed).subtracting(differing).sorted() == [], "listed cases that pass or do not exist")
    }

    static func component(_ name: String, of url: WHATWG.URL) -> String? {
        switch name {
        case "href": url.api.href
        case "protocol": url.api.protocol
        case "username": url.api.username
        case "password": url.api.password
        case "host": url.api.host
        case "hostname": url.api.hostname
        case "port": url.api.port
        case "pathname": url.api.pathname
        case "search": url.api.search
        case "searchParams": url.searchParams.description
        case "hash": url.api.hash
        case "origin": url.api.origin
        default: nil
        }
    }

    static func matches(_ url: WHATWG.URL, _ expected: IETF.RFC.`8259`.Value) -> Bool {
        let names = [
            "href", "protocol", "username", "password", "host", "hostname", "port", "pathname", "search",
            "searchParams", "hash", "origin",
        ]
        return names.allSatisfy { name in
            guard let value = expected[name]?.string else { return true }
            return component(name, of: url) == value
        }
    }

    static func parses(_ test: IETF.RFC.`8259`.Value) throws -> Bool {
        let input = try #require(test["input"]?.string)
        var base: WHATWG.URL?
        if let text = test["base"]?.string {
            guard let parsed = WHATWG.URL(parsing: text) else { return false }
            base = parsed
        }
        let url = WHATWG.URL(parsing: input, base: base)
        if test["failure"]?.bool == true { return url == nil }
        return url.map { matches($0, test) } ?? false
    }

    static func sets(_ property: String, _ test: IETF.RFC.`8259`.Value) throws -> Bool {
        let expected = try #require(test["expected"])
        let value = try #require(test["new_value"]?.string)
        let href = try #require(test["href"]?.string)
        guard property != "href" else {
            return WHATWG.URL(parsing: value).map { matches($0, expected) } ?? false
        }
        guard var url = WHATWG.URL(parsing: href) else { return false }
        switch property {
        case "protocol": url.api.protocol = value
        case "username": url.api.username = value
        case "password": url.api.password = value
        case "host": url.api.host = value
        case "hostname": url.api.hostname = value
        case "port": url.api.port = value
        case "pathname": url.api.pathname = value
        case "search": url.api.search = value
        case "hash": url.api.hash = value
        default: return false
        }
        return matches(url, expected)
    }

    static func converts(_ test: IETF.RFC.`8259`.Value) throws -> Bool {
        let input = try #require(test["input"]?.string)
        let url = WHATWG.URL(parsing: "https://\(input)/x")
        guard let output = test["output"]?.string else { return url == nil }
        guard let url else { return false }
        return component("host", of: url) == output && component("hostname", of: url) == output
            && url.path.description == "/x" && url.description == "https://\(output)/x"
    }

    static func encodes(_ input: String, as encoding: String, to output: String, utf8: String) -> Bool {
        guard encoding == "utf-8",
            let url = WHATWG.URL(parsing: "https://doesnotmatter.invalid/?\(input)#\(input)")
        else { return false }
        return url.query == output && url.fragment == utf8
    }

    @Test func `parses each case of urltestdata`() throws {
        let cases = try Self.objects("urltestdata.json").enumerated().map { index, test in
            try Case(id: "\(index)", passes: Self.parses(test))
        }
        try Self.check("urltestdata.json", count: 987, cases)
    }

    @Test func `sets each case of setters_tests`() throws {
        var cases: [Case] = []
        for (property, tests) in try #require(Self.fixture("setters_tests.json").object) {
            guard property != "comment" else { continue }
            for (index, test) in try #require(tests.array).enumerated() {
                try cases.append(Case(id: "\(property)/\(index)", passes: Self.sets(property, test)))
            }
        }
        try Self.check("setters_tests.json", count: 284, cases)
    }

    @Test func `converts each domain of toascii`() throws {
        let cases = try Self.objects("toascii.json").enumerated().map { index, test in
            try Case(id: "\(index)", passes: Self.converts(test))
        }
        try Self.check("toascii.json", count: 87, cases)
    }

    @Test func `encodes each case of percent-encoding`() throws {
        var cases: [Case] = []
        for (index, test) in try Self.objects("percent-encoding.json").enumerated() {
            let input = try #require(test["input"]?.string)
            let outputs = try #require(test["output"]?.object)
            let utf8 = try #require(outputs["utf-8"]?.string)
            for (encoding, output) in outputs {
                let output = try #require(output.string)
                let passes = Self.encodes(input, as: encoding, to: output, utf8: utf8)
                cases.append(Case(id: "\(index)/\(encoding)", passes: passes))
            }
        }
        try Self.check("percent-encoding.json", count: 18, cases)
    }
}
