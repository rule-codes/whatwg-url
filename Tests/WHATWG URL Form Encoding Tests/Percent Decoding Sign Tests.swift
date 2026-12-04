import Testing

@testable import WHATWG_URL_Form_Encoding

enum `Percent Decoding Sign Tests` {}

extension `Percent Decoding Sign Tests` {
    @Suite
    struct `Form percent decoding of signed hex` {
        @Test(arguments: ["%+F", "a%-0b", "%-F"])
        func `a percent sign followed by a sign character is invalid`(_ input: String) {
            #expect(throws: WHATWG.Form_URL_Encoded.PercentEncoding.Error.self) {
                try WHATWG.Form_URL_Encoded.PercentEncoding.decode(input)
            }
        }

        @Test
        func `lowercase and uppercase hex digits still decode`() throws {
            #expect(try WHATWG.Form_URL_Encoded.PercentEncoding.decode("%4a%4A") == "JJ")
        }
    }
}
