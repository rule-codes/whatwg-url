import IETF_RFC_3986

extension WHATWG.URL {

    struct Builder {
        var scheme: Scheme?
        var username: String = ""
        var password: String = ""
        var host: Host?
        var port: IETF.RFC.`3986`.URI.Port?
        var path: Path = .list([])
        var query: String?
        var fragment: String?
    }
}

extension WHATWG.URL.Builder {
    mutating func pushPathSegment(_ segment: String) {
        switch path {
        case .list(var segments):
            segments.append(segment)
            path = .list(segments)

        case .opaque:
            break
        }
    }

    mutating func popPathSegment() {
        switch path {
        case .list(var segments):
            if !segments.isEmpty {
                segments.removeLast()
            }
            path = .list(segments)

        case .opaque:
            break
        }
    }

    func build() throws(WHATWG.URL.Error) -> WHATWG.URL {
        guard let scheme else {
            throw .invalidScheme("")
        }

        return WHATWG.URL(
            scheme: scheme,
            username: username,
            password: password,
            host: host,
            port: port,
            path: path,
            query: query,
            fragment: fragment
        )
    }
}
