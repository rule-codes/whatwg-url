import Byte
import Testing
import WHATWG_URL

@Suite
struct `WHATWG.URL.Scheme Tests` {

    @Test(arguments: [
        ("HTTPS", "https"),
        ("a1+-.Z", "a1+-.z"),
        ("Coap+WebSocket+Secure", "coap+websocket+secure"),
    ])
    func `a scheme is lowercased from text and from bytes`(text: String, value: String) throws {
        #expect(try WHATWG.URL.Scheme(text).value == value)
        #expect(try WHATWG.URL.Scheme(ascii: [Byte](utf8: text)).value == value)
        #expect(try WHATWG.URL.Scheme(ascii: [Byte](utf8: text).lazy.map { $0 }).value == value)
    }

    @Test(arguments: [
        ("", WHATWG.URL.Scheme.Error.emptyScheme),
        ("1a", .mustStartWithAlpha("1")),
        ("+", .mustStartWithAlpha("+")),
        ("a_b", .invalidCharacter("_")),
        ("ab:", .invalidCharacter(":")),
    ])
    func `text that is no scheme says why`(text: String, error: WHATWG.URL.Scheme.Error) {
        #expect(throws: error) { try WHATWG.URL.Scheme(text) }
        #expect(throws: error) { try WHATWG.URL.Scheme(ascii: [Byte](utf8: text)) }
    }
}
