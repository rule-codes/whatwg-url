import ASCII
import IETF_RFC_3986

extension WHATWG.URL {

    struct Parser<Bytes: BidirectionalCollection<UInt8>> where Bytes.SubSequence == Bytes {

        private var rest: Bytes

        private var url: WHATWG.URL

        private init(_ rest: Bytes, _ url: WHATWG.URL) {
            self.rest = rest
            self.url = url
        }
    }
}

extension WHATWG.URL.Parser {

    static func parse(_ bytes: Bytes, in context: WHATWG.URL.ParsingContext) throws(WHATWG.URL.Error) -> WHATWG.URL {
        var input = bytes.drop { $0 <= ASCII.SPACE.sp }
        while let last = input.last, last <= ASCII.SPACE.sp {
            input = input.dropLast()
        }

        guard !input.isEmpty else {
            guard let base = context.base else { throw .emptyInput }
            return base
        }

        let name = input.prefix(while: WHATWG.URL.Scheme.isCharacter)
        let afterName = input.dropFirst(name.count)
        let isName = WHATWG.URL.Scheme.error(in: name) == nil
        if isName && afterName.first == ASCII.Character.Graphic.colon {
            var parser = Self(afterName.dropFirst(), WHATWG.URL(scheme: WHATWG.URL.Scheme(lowercasing: name)))
            try parser.parseAfterScheme()
            return parser.url
        }

        guard let base = context.base else {
            throw .invalidScheme(isName ? text(name).lowercased() : text(input))
        }
        if case .opaque = base.path, input.first != ASCII.Character.Graphic.numberSign {
            throw .invalidStructure("Only a fragment resolves against an opaque path")
        }
        var parser = Self(input, WHATWG.URL(scheme: base.scheme, host: base.host, port: base.port))
        try parser.parseReference(to: base)
        return parser.url
    }

    private static func text(_ bytes: Bytes) -> String {
        String(decoding: bytes, as: UTF8.self)
    }

    private static func isDelimiter(_ byte: UInt8) -> Bool {
        byte == ASCII.Character.Graphic.solidus || byte == ASCII.Character.Graphic.questionMark
            || byte == ASCII.Character.Graphic.numberSign
    }

    private static func encode(_ bytes: Bytes, using set: WHATWG.URL.PercentEncoding.EncodeSet) -> String {
        WHATWG.URL.PercentEncoding.encode(text(bytes).utf8, using: set)
    }

    private mutating func take(while predicate: (UInt8) -> Bool) -> Bytes {
        let run = rest.prefix(while: predicate)
        rest = rest.dropFirst(run.count)
        return run
    }

    private mutating func skip(_ byte: UInt8) -> Bool {
        guard rest.first == byte else { return false }
        rest = rest.dropFirst()
        return true
    }
}

extension WHATWG.URL.Parser {

    private mutating func parseAfterScheme() throws(WHATWG.URL.Error) {
        if url.isSpecial {
            guard skip(ASCII.Character.Graphic.solidus), skip(ASCII.Character.Graphic.solidus) else {
                throw .invalidStructure("Missing // after special scheme")
            }
            try parseAuthority()
        } else if !skip(ASCII.Character.Graphic.solidus) {
            parseOpaquePath()
        } else if skip(ASCII.Character.Graphic.solidus) {
            try parseAuthority()
        } else {
            parsePath()
        }
    }

    private mutating func parseReference(to base: WHATWG.URL) throws(WHATWG.URL.Error) {
        if skip(ASCII.Character.Graphic.solidus) {
            if skip(ASCII.Character.Graphic.solidus) {
                url.host = nil
                url.port = nil
                try parseAuthority()
            } else {
                url.username = base.username
                url.password = base.password
                parsePathStart()
            }
            return
        }
        url.username = base.username
        url.password = base.password
        url.path = base.path
        if rest.first == ASCII.Character.Graphic.numberSign {
            url.query = base.query
            parseQueryAndFragment()
        } else if rest.first == ASCII.Character.Graphic.questionMark {
            parseQueryAndFragment()
        } else {
            url.path.removeLast()
            parsePath()
        }
    }

    private mutating func parseAuthority() throws(WHATWG.URL.Error) {
        let authority = rest.prefix { !Self.isDelimiter($0) }
        let hasCredentials = authority.contains(ASCII.Character.Graphic.commercialAt)
        if let at = authority.lastIndex(of: ASCII.Character.Graphic.commercialAt) {
            let credentials = authority[..<at]
            rest = rest.dropFirst(credentials.count).dropFirst()
            let username = credentials.prefix { $0 != ASCII.Character.Graphic.colon }
            url.username = Self.encode(username, using: .userinfo)
            url.password = Self.encode(credentials.dropFirst(username.count).dropFirst(), using: .userinfo)
        }
        try parseHost()
        if url.host == .empty,
            hasCredentials || rest.first == ASCII.Character.Graphic.colon
                || (url.isSpecial && url.scheme != .file)
        {
            throw .invalidHost(.emptyHostNotAllowed)
        }
        if skip(ASCII.Character.Graphic.colon) {
            try parsePort()
        }
        parsePathStart()
    }

    private mutating func parseHost() throws(WHATWG.URL.Error) {
        var isInBrackets = false
        let host = take { byte in
            if byte == ASCII.Character.Graphic.leftBracket {
                isInBrackets = true
            } else if byte == ASCII.Character.Graphic.rightBracket {
                isInBrackets = false
            }
            return isInBrackets || !(byte == ASCII.Character.Graphic.colon || Self.isDelimiter(byte))
        }
        do throws(WHATWG.URL.Host.Error) {
            url.host = try WHATWG.URL.Host(Self.text(host), in: url.isSpecial ? .special : .nonSpecial)
        } catch {
            throw .invalidHost(error)
        }
    }

    private mutating func parsePort() throws(WHATWG.URL.Error) {
        let digits = Self.text(take(while: ASCII.Classification.isDigit))
        if let next = rest.first, !Self.isDelimiter(next),
            !(next == ASCII.Character.Graphic.reverseSolidus && url.isSpecial)
        {
            throw .invalidPort(digits + String(decoding: CollectionOfOne(next), as: UTF8.self))
        }
        guard !digits.isEmpty else { return }
        guard let value = UInt16(digits) else { throw .invalidPort(digits) }
        let port = IETF.RFC.`3986`.URI.Port(value)
        if port != WHATWG.URL.Scheme.defaultPort(for: url.scheme) {
            url.port = port
        }
    }
}

extension WHATWG.URL.Parser {

    private mutating func parsePathStart() {
        let hasRoot = skip(ASCII.Character.Graphic.solidus)
        let hasPath = rest.first.map { !Self.isDelimiter($0) } ?? false
        if url.isSpecial || hasRoot || hasPath {
            parsePath()
        } else {
            parseQueryAndFragment()
        }
    }

    private mutating func parsePath() {
        var isAtEnd = false
        while !isAtEnd {
            let segment = WHATWG.URL.PercentEncoding.decode(Self.text(take { !Self.isDelimiter($0) }))
            isAtEnd = !skip(ASCII.Character.Graphic.solidus)
            if segment == ".." {
                url.path.removeLast()
            }
            if segment != ".." && segment != "." {
                url.path.append(segment)
            } else if isAtEnd {
                url.path.append("")
            }
        }
        parseQueryAndFragment()
    }

    private mutating func parseOpaquePath() {
        let path = take { $0 != ASCII.Character.Graphic.questionMark && $0 != ASCII.Character.Graphic.numberSign }
        url.path = .opaque(WHATWG.URL.PercentEncoding.encode(path, using: .control))
        parseQueryAndFragment()
    }

    private mutating func parseQueryAndFragment() {
        if skip(ASCII.Character.Graphic.questionMark) {
            url.query = Self.encode(
                take { $0 != ASCII.Character.Graphic.numberSign },
                using: url.isSpecial ? .specialQuery : .query
            )
        }
        if skip(ASCII.Character.Graphic.numberSign) {
            url.fragment = Self.encode(rest, using: .fragment)
        }
    }
}
