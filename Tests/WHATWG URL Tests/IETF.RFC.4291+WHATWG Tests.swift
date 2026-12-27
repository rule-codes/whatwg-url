import IETF_RFC_4291
import Testing
import WHATWG_URL

@Suite
struct `IETF.RFC.4291+WHATWG Tests` {

    @Test(arguments: [
        ("::", "[::]"),
        ("[::1]", "[::1]"),
        ("fe80::1%eth0", "[fe80::1]"),
        ("1:2:3:4:5:6:7:8", "[1:2:3:4:5:6:7:8]"),
        ("1:0:0:4:0:0:0:8", "[1:0:0:4::8]"),
        ("1::4:0:0:7:8", "[1::4:0:0:7:8]"),
        ("1:0:3:4:5:6:7:8", "[1:0:3:4:5:6:7:8]"),
        ("1:2:3:4:5:6::", "[1:2:3:4:5:6::]"),
        ("::ffff:192.0.2.1", "[::ffff:c000:201]"),
        ("::0.0.0.0", "[::]"),
        ("1:2:3:4:5:6:10.20.30.40", "[1:2:3:4:5:6:a14:1e28]"),
    ])
    func `an address is written in its shortest form without dots`(text: String, written: String) throws {
        let address = try #require(IETF.RFC.`4291`.IPv6.Address(whatwgString: text))
        #expect(WHATWG.URL.Host.ipv6(address).description == written)
    }

    @Test(arguments: [
        "", "[]", "[::1", "::1]", "1:2:3:4:5:6:7", "1:2:3:4:5:6:7:8:9", "1::2::3", ":::", ":1:2:3:4:5:6:7",
        "1:2:3:4:5:6:7:", "12345::", "g::", "::1.2.3", "::1.2.3.256", "::0x1.2.3.4", "::01.2.3.4", "::1.2.3.00",
        "1.2.3.4", "::1.2.3.4:5",
    ])
    func `text that the standard refuses is no address`(text: String) {
        #expect(IETF.RFC.`4291`.IPv6.Address(whatwgString: text) == nil)
    }
}
