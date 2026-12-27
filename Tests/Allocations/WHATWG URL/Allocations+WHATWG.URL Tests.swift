#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import Testing
    import WHATWG_URL

    extension Allocations {
        static let address: [Byte] = [Byte](utf8: "https://example.com/a/b?c=d#e")
        static let path: [Byte] = [Byte](utf8: "a/b/c")
        static let scheme: [Byte] = [Byte](utf8: "https")

        @Test
        func `WHATWG.URL.init(ascii:in:) by hand`() {
            Self.record("WHATWG.URL.init(ascii:in:)", expected: 4) {
                do { Benchmark.consume(try WHATWG.URL(ascii: Self.address, in: .none)) } catch {}
            }
        }

        @Test
        func `WHATWG.URL.Path.init(ascii:in:) by hand`() {
            Self.record("WHATWG.URL.Path.init(ascii:in:)", expected: 9) {
                do { Benchmark.consume(try WHATWG.URL.Path(ascii: Self.path, in: .list)) } catch {}
            }
        }

        @Test
        func `WHATWG.URL.Scheme.init(ascii:) by hand`() {
            Self.record("WHATWG.URL.Scheme.init(ascii:)", expected: 0) {
                do { Benchmark.consume(try WHATWG.URL.Scheme(ascii: Self.scheme)) } catch {}
            }
        }

        @Test
        func `WHATWG.URL.Domain.description by hand`() throws {
            let domain = try WHATWG.URL.Domain("example.com")
            Self.record("WHATWG.URL.Domain.description", expected: 0) {
                Benchmark.consume(domain.description)
            }
        }

        @Test
        func `WHATWG.URL.Reference.resolved(against:) allocates the path of its result`() throws {
            let base = try WHATWG.URL("https://example.com/en")
            let reference = WHATWG.URL.Reference("a")
            Self.record("WHATWG.URL.Reference.resolved(against:)", expected: 1) {
                Benchmark.consume(reference.resolved(against: base))
            }
        }

        @Test
        func `WHATWG.URL.Path.append(_:) by hand`() {
            Self.record("WHATWG.URL.Path.append(_:)", expected: 1) {
                var path = WHATWG.URL.Path.emptyList
                path.append("a")
                Benchmark.consume(path)
            }
        }

        @Test
        func `WHATWG.URL.Search.Params.append(_:_:) by hand`() {
            Self.record("WHATWG.URL.Search.Params.append(_:_:)", expected: 1) {
                var parameters = WHATWG.URL.Search.Params()
                parameters.append("a", "b")
                Benchmark.consume(parameters)
            }
        }

        @Test
        func `WHATWG.URL.Search.Params.init(_:) keeps the array of its pairs`() {
            let query = "?a=b"
            Self.record("WHATWG.URL.Search.Params.init(_:)", expected: 1) {
                Benchmark.consume(WHATWG.URL.Search.Params(query))
            }
        }
    }
#endif
