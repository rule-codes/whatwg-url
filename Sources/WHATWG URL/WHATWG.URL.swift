public import IETF_RFC_3986
internal import Product_Macro
import WHATWG_URL_Form_Encoding

extension WHATWG {
    @Memberwise
    @frozen public struct URL: Hashable {

        public var scheme: Scheme

        public var username: String = ""

        public var password: String = ""

        public var host: Host?

        public var port: IETF.RFC.`3986`.URI.Port?

        public var path: Path = .emptyList

        public var query: String?

        public var fragment: String?
    }
}

extension WHATWG.URL {

    public var isSpecial: Bool {
        Scheme.isSpecial(scheme)
    }

    public var searchParams: Search.Params {
        get {
            if let query {
                return Search.Params("?" + query)
            }
            return Search.Params()
        }
        set {
            let serialized = newValue.description
            query = serialized.isEmpty ? nil : serialized
        }
    }
}

extension WHATWG.URL {

    public var href: Href {
        Href(self)
    }

    public var origin: String {

        if scheme.value == "blob", case .opaque(let inner) = path,
            let url = WHATWG.URL(parsing: inner), url.scheme == .http || url.scheme == .https
        {
            return url.origin
        }

        guard isSpecial else {
            return "null"
        }

        var output = scheme.value + "://"

        if let host {
            output += host.description
        }

        if let port, Scheme.defaultPort(for: scheme) != port {
            output += ":" + String(port.value)
        }

        return output
    }
}
