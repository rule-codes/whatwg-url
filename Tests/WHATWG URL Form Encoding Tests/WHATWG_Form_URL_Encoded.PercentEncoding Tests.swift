import Byte
import Testing

@testable import WHATWG_URL_Form_Encoding

@Suite
struct `WHATWG.Form_URL_Encoded.PercentEncoding Tests` {

    @Test
    func `an empty string encodes to an empty string`() {
        #expect(WHATWG.Form_URL_Encoded.PercentEncoding.encode("", space: .plus).isEmpty)
    }

    @Test
    func `every space encodes as a plus`() {
        #expect(WHATWG.Form_URL_Encoded.PercentEncoding.encode("   ", space: .plus) == "+++")
        #expect(
            WHATWG.Form_URL_Encoded.PercentEncoding.encode("first second third", space: .plus)
                == "first+second+third"
        )
    }

    @Test
    func `a literal plus is percent-encoded`() {
        #expect(WHATWG.Form_URL_Encoded.PercentEncoding.encode("a+b", space: .plus) == "a%2Bb")
    }

    @Test
    func `a plus decodes as a space`() throws {
        #expect(
            try WHATWG.Form_URL_Encoded.PercentEncoding.decode("John+Doe", space: .plus)
                == "John Doe"
        )
    }

    @Test
    func `tilde, parentheses and exclamation mark inside text are percent-encoded`() {
        #expect(
            WHATWG.Form_URL_Encoded.PercentEncoding.encode("test~value", space: .plus)
                == "test%7Evalue"
        )
        #expect(
            WHATWG.Form_URL_Encoded.PercentEncoding.encode("func(arg)", space: .plus)
                == "func%28arg%29"
        )
        #expect(
            WHATWG.Form_URL_Encoded.PercentEncoding.encode("Hello World!", space: .plus)
                == "Hello+World%21"
        )
    }

    @Test
    func `only alphanumerics and asterisk, hyphen, period, underscore stay unencoded`() {
        #expect(
            WHATWG.Form_URL_Encoded.PercentEncoding.encode("abc123*-._", space: .plus)
                == "abc123*-._"
        )
        #expect(
            WHATWG.Form_URL_Encoded.PercentEncoding.encode(
                "!@#$^&()+={}[]|\\:;\"'<>?,/~",
                space: .plus
            )
                == "%21%40%23%24%5E%26%28%29%2B%3D%7B%7D%5B%5D%7C%5C%3A%3B%22%27%3C%3E%3F%2C%2F%7E"
        )
    }

    @Test
    func `a percent escape followed by a non-ASCII octet is invalid`() {
        #expect(throws: (any Swift.Error).self) {
            try WHATWG.Form_URL_Encoded.PercentEncoding.decode("%\u{FF}1")
        }
        #expect(throws: (any Swift.Error).self) {
            try WHATWG.Form_URL_Encoded.PercentEncoding.decode("%1\u{80}")
        }
    }
}

extension `WHATWG.Form_URL_Encoded.PercentEncoding Tests` {
    @Test
    func `decoding that keeps invalid escapes decodes the valid ones`() {
        let decoded = WHATWG.Form_URL_Encoded.PercentEncoding.decode(keepingInvalidEscapes: "a+%41%zz%")
        #expect(decoded == "a A%zz%")
    }
}

extension `WHATWG.Form_URL_Encoded.PercentEncoding Tests` {
    @Test
    func `text is cut at the room it was given`() {
        let text = WHATWG.Form_URL_Encoded.PercentEncoding.string(capacity: 2) { append in
            for byte in [Byte](utf8: "abc") { append(byte) }
        }
        #expect(text == "ab")
    }

    @Test(
        arguments: [
            ("%", .unexpectedEndOfInput),
            ("a%4", .unexpectedEndOfInput),
            ("%zz", .invalidPercentEncoding(position: 0, found: "%zz")),
            ("%41é%4g", .invalidPercentEncoding(position: 4, found: "%4g")),
            ("%\u{301}41", .unexpectedEndOfInput),
        ] as [(String, WHATWG.Form_URL_Encoded.PercentEncoding.Error)]
    )
    func `a bad escape is reported with its place`(
        text: String,
        error: WHATWG.Form_URL_Encoded.PercentEncoding.Error
    ) {
        #expect(throws: error) { try WHATWG.Form_URL_Encoded.PercentEncoding.decode(text) }
    }

    @Test
    func `decoding that keeps invalid escapes leaves a plus when spaces are escaped`() {
        #expect(
            WHATWG.Form_URL_Encoded.PercentEncoding.decode(keepingInvalidEscapes: "a+%2B%4", space: .percentEscaped)
                == "a++%4"
        )
    }
}
