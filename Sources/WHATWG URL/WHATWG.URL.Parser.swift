import ASCII
import Byte
import IETF_RFC_3986

extension WHATWG.URL {

    struct Parser: ~Escapable {

        private let bytes: Swift::Span<Byte>

        private var position: Int

        private var url: WHATWG.URL

        @_lifetime(copy bytes)
        private init(_ bytes: Swift::Span<Byte>, at position: Int, _ url: WHATWG.URL) {
            self.bytes = bytes
            self.position = position
            self.url = url
        }
    }
}

extension WHATWG.URL.Parser {

    static func parse(_ bytes: Swift::Span<Byte>, in context: WHATWG.URL.ParsingContext) throws(WHATWG.URL.Error) -> WHATWG.URL {
        var bounds = bytes.indices
        while let first = bounds.first, isTrimmed(bytes[first]) { bounds.removeFirst() }
        while let last = bounds.last, isTrimmed(bytes[last]) { bounds.removeLast() }
        let input = bytes.extracting(bounds)

        guard !input.isEmpty else {
            guard let base = context.base else { throw .emptyInput }
            return base
        }

        let end = input.indices.first { !WHATWG.URL.Scheme.isCharacter(input[$0]) } ?? input.count
        let name = input.extracting(..<end)
        let isName = WHATWG.URL.Scheme.error(in: name) == nil
        if isName && end < input.count && input[end] == ASCII.Code.colon.byte {
            var parser = Self(input, at: end + 1, WHATWG.URL(scheme: WHATWG.URL.Scheme(lowercasing: name)))
            try parser.parseAfterScheme()
            return parser.url
        }

        guard let base = context.base else {
            throw .invalidScheme(isName ? text(name).lowercased() : text(input))
        }
        if case .opaque = base.path, input[0] != ASCII.Code.numberSign.byte {
            throw .invalidStructure("Only a fragment resolves against an opaque path")
        }
        var parser = Self(input, at: 0, WHATWG.URL(scheme: base.scheme, host: base.host, port: base.port))
        try parser.parseReference(to: base)
        return parser.url
    }

    private static func isTrimmed(_ byte: Byte) -> Bool {
        byte == ASCII.Code.sp.byte || (ASCII.Classification.isControl(byte) && byte != ASCII.Code.del.byte)
    }

    private static func isDelimiter(_ byte: Byte) -> Bool {
        byte == ASCII.Code.solidus.byte || byte == ASCII.Code.questionMark.byte || byte == ASCII.Code.numberSign.byte
    }

    private static func text(_ bytes: borrowing Swift::Span<Byte>) -> String {
        bytes.withUnsafeBytes { unsafe String(decoding: $0, as: UTF8.self) }
    }

    private func text(_ range: Range<Int>) -> String {
        Self.text(bytes.extracting(range))
    }

    private func encode(_ range: Range<Int>, using set: WHATWG.URL.PercentEncoding.EncodeSet) -> String {
        WHATWG.URL.PercentEncoding.encode(text(range), using: set)
    }

    private var next: Byte? {
        position < bytes.count ? bytes[position] : nil
    }

    private func end(while predicate: (Byte) -> Bool) -> Int {
        var end = position
        while end < bytes.count, predicate(bytes[end]) { end += 1 }
        return end
    }

    private mutating func take(while predicate: (Byte) -> Bool) -> Range<Int> {
        let start = position
        position = end(while: predicate)
        return start..<position
    }

    private mutating func skip(_ code: ASCII.Code) -> Bool {
        guard next == code.byte else { return false }
        position += 1
        return true
    }
}

extension WHATWG.URL.Parser {

    private mutating func parseAfterScheme() throws(WHATWG.URL.Error) {
        if url.isSpecial {
            guard skip(.solidus), skip(.solidus) else {
                throw .invalidStructure("Missing // after special scheme")
            }
            try parseAuthority()
        } else if !skip(.solidus) {
            parseOpaquePath()
        } else if skip(.solidus) {
            try parseAuthority()
        } else {
            parsePath()
        }
    }

    private mutating func parseReference(to base: WHATWG.URL) throws(WHATWG.URL.Error) {
        if skip(.solidus) {
            if skip(.solidus) {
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
        if next == ASCII.Code.numberSign.byte {
            url.query = base.query
            parseQueryAndFragment()
        } else if next == ASCII.Code.questionMark.byte {
            parseQueryAndFragment()
        } else {
            url.path.removeLast()
            parsePath()
        }
    }

    private mutating func parseAuthority() throws(WHATWG.URL.Error) {
        let authority = position..<end { !Self.isDelimiter($0) }
        let at = authority.last { bytes[$0] == ASCII.Code.commercialAt.byte }
        if let at {
            let colon = (position..<at).first { bytes[$0] == ASCII.Code.colon.byte } ?? at
            url.username = encode(position..<colon, using: .userinfo)
            url.password = encode(min(colon + 1, at)..<at, using: .userinfo)
            position = at + 1
        }
        try parseHost()
        if url.host == .empty,
            at != nil || next == ASCII.Code.colon.byte
                || (url.isSpecial && url.scheme != .file)
        {
            throw .invalidHost(.emptyHostNotAllowed)
        }
        if skip(.colon) {
            try parsePort()
        }
        parsePathStart()
    }

    private mutating func parseHost() throws(WHATWG.URL.Error) {
        var isInBrackets = false
        let host = take { byte in
            if byte == ASCII.Code.leftBracket.byte {
                isInBrackets = true
            } else if byte == ASCII.Code.rightBracket.byte {
                isInBrackets = false
            }
            return isInBrackets || !(byte == ASCII.Code.colon.byte || Self.isDelimiter(byte))
        }
        do throws(WHATWG.URL.Host.Error) {
            url.host = try WHATWG.URL.Host(text(host), in: url.isSpecial ? .special : .nonSpecial)
        } catch {
            throw .invalidHost(error)
        }
    }

    private mutating func parsePort() throws(WHATWG.URL.Error) {
        let digits = text(take(while: ASCII.Classification.isDigit))
        if let next, !Self.isDelimiter(next),
            !(next == ASCII.Code.reverseSolidus.byte && url.isSpecial)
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
        let hasRoot = skip(.solidus)
        let hasPath = next.map { !Self.isDelimiter($0) } ?? false
        if url.isSpecial || hasRoot || hasPath {
            parsePath()
        } else {
            parseQueryAndFragment()
        }
    }

    private mutating func parsePath() {
        var isAtEnd = false
        while !isAtEnd {
            let segment = WHATWG.URL.PercentEncoding.decode(text(take { !Self.isDelimiter($0) }))
            isAtEnd = !skip(.solidus)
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
        let path = take { $0 != ASCII.Code.questionMark.byte && $0 != ASCII.Code.numberSign.byte }
        url.path = .opaque(WHATWG.URL.PercentEncoding.encode(bytes.extracting(path), using: .control))
        parseQueryAndFragment()
    }

    private mutating func parseQueryAndFragment() {
        if skip(.questionMark) {
            url.query = encode(
                take { $0 != ASCII.Code.numberSign.byte },
                using: url.isSpecial ? .specialQuery : .query
            )
        }
        if skip(.numberSign) {
            url.fragment = encode(position..<bytes.count, using: .fragment)
        }
    }
}
