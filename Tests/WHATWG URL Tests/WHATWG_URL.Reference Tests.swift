import Testing

@testable import WHATWG_URL

@Suite
struct `WHATWG.URL.Reference Tests` {

    @Test
    func `a relative reference resolves against the base`() throws {
        let base = try WHATWG.URL("https://example.com/en/page")
        #expect(WHATWG.URL.Reference("../terms").resolved(against: base)?.description == "https://example.com/terms")
    }

    @Test
    func `an absolute reference keeps its own origin`() throws {
        let base = try WHATWG.URL("https://example.com/")
        #expect(WHATWG.URL.Reference("https://other.org/a").resolved(against: base)?.description == "https://other.org/a")
    }

    @Test
    func `text that is no URL does not resolve`() throws {
        let base = try WHATWG.URL("https://example.com/")
        #expect(WHATWG.URL.Reference("http://[bad").resolved(against: base) == nil)
    }
}
