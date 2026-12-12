#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import Testing
    import WHATWG_URL_Form_Encoding

    extension Allocations {
        static let encoded: [Byte] = [Byte](utf8: "a%20b")

        @Test
        func `WHATWG.Form_URL_Encoded.EncodedString.init(ascii:) by hand`() {
            Self.record("WHATWG.Form_URL_Encoded.EncodedString.init(ascii:)", expected: 1) {
                Benchmark.consume(WHATWG.Form_URL_Encoded.EncodedString(ascii: Self.encoded))
            }
        }
    }
#endif
