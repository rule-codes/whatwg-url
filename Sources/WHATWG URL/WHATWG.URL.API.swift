import ASCII
import IETF_RFC_3986

extension WHATWG.URL {

    @frozen public struct API: Hashable {

        public var url: WHATWG.URL

        public init(_ url: WHATWG.URL) {
            self.url = url
        }
    }
}

extension WHATWG.URL {

    public var api: API {
        get { API(self) }
        set { self = newValue.url }
    }
}

extension WHATWG.URL.API {

    public var href: String { url.description }

    public var origin: String { url.origin }

    public var `protocol`: String {
        get { url.scheme.value + ":" }
        set { set(.scheme, to: newValue) }
    }

    public var username: String {
        get { url.username }
        set {
            guard canHaveCredentials else { return }
            url.username = WHATWG.URL.PercentEncoding.encode(newValue, using: .userinfo)
        }
    }

    public var password: String {
        get { url.password }
        set {
            guard canHaveCredentials else { return }
            url.password = WHATWG.URL.PercentEncoding.encode(newValue, using: .userinfo)
        }
    }

    // swift-linter:disable:next raw concept
    // REASON: the URL API's host attribute is text: a host, then a colon and a port where the URL has one. WHATWG.URL.Host holds the host alone.
    public var host: String {
        get { url.port.map { hostname + ":" + String($0.value) } ?? hostname }
        set {
            guard !hasOpaquePath else { return }
            set(.host, to: newValue)
        }
    }

    public var hostname: String {
        get { url.host?.description ?? "" }
        set {
            guard !hasOpaquePath else { return }
            set(.hostname, to: newValue)
        }
    }

    public var port: String {
        get { url.port.map { String($0.value) } ?? "" }
        set {
            guard canHaveCredentials else { return }
            if newValue.isEmpty {
                url.port = nil
            } else {
                set(.port, to: newValue)
            }
        }
    }

    public var pathname: String {
        get { url.path.description }
        set {
            guard !hasOpaquePath else { return }
            set(.path, to: newValue)
        }
    }

    public var search: String {
        get { url.query.flatMap { $0.isEmpty ? nil : "?" + $0 } ?? "" }
        set {
            if newValue.isEmpty {
                url.query = nil
            } else {
                set(.query, to: Self.text(newValue, without: .questionMark))
            }
        }
    }

    public var hash: String {
        get { url.fragment.flatMap { $0.isEmpty ? nil : "#" + $0 } ?? "" }
        set {
            if newValue.isEmpty {
                url.fragment = nil
            } else {
                set(.fragment, to: Self.text(newValue, without: .numberSign))
            }
        }
    }
}

extension WHATWG.URL.API {

    private var hasOpaquePath: Bool {
        if case .opaque = url.path { true } else { false }
    }

    private var canHaveCredentials: Bool {
        url.host != nil && url.host != .empty && url.scheme != .file
    }

    private mutating func set(_ part: WHATWG.URL.Parser.Part, to value: String) {
        let text = WHATWG.URL.withoutTabsAndNewlines(value)
        url = text.utf8.span.bytes { WHATWG.URL.Parser.set(part, of: url, to: $0) }
    }

    private static func text(_ value: String, without mark: ASCII.Code) -> String {
        value.utf8.first == mark.byte.bitPattern ? String(Substring(value.utf8.dropFirst())) : value
    }
}
