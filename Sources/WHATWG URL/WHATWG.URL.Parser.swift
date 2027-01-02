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

        let end = input.indices.first { !WHATWG.URL.Scheme.isCharacter(input[$0]) } ?? input.count
        let name = input.extracting(..<end)
        let isName = WHATWG.URL.Scheme.error(in: name) == nil
        if isName && end < input.count && input[end] == ASCII.Code.colon.byte {
            var parser = Self(input, at: end + 1, WHATWG.URL(scheme: WHATWG.URL.Scheme(lowercasing: name)))
            try parser.parseAfterScheme(in: context)
            return parser.url
        }

        guard let base = context.base else {
            if input.isEmpty { throw .emptyInput }
            throw .invalidScheme(isName ? text(name).lowercased() : text(input))
        }
        var parser = Self(input, at: 0, WHATWG.URL(scheme: base.scheme))
        if case .opaque = base.path {
            guard parser.next == ASCII.Code.numberSign.byte else {
                throw .invalidStructure("Only a fragment resolves against an opaque path")
            }
            parser.url = base
            parser.parseQueryAndFragment()
        } else if base.scheme == .file {
            try parser.parseFile(against: base)
        } else {
            try parser.parseRelative(to: base)
        }
        return parser.url
    }

    private static func isTrimmed(_ byte: Byte) -> Bool {
        byte == ASCII.Code.sp.byte || (ASCII.Classification.isControl(byte) && byte != ASCII.Code.del.byte)
    }

    static func text(_ bytes: borrowing Swift::Span<Byte>) -> String {
        bytes.withUnsafeBytes { unsafe String(decoding: $0, as: UTF8.self) }
    }

    private func text(_ range: Range<Int>) -> String {
        Self.text(bytes.extracting(range))
    }

    private func encode(_ range: Range<Int>, using set: WHATWG.URL.PercentEncoding.EncodeSet) -> String {
        WHATWG.URL.PercentEncoding.encode(bytes.extracting(range), using: set)
    }

    private var next: Byte? {
        position < bytes.count ? bytes[position] : nil
    }

    private func isSolidus(_ byte: Byte) -> Bool {
        byte == ASCII.Code.solidus.byte || (byte == ASCII.Code.reverseSolidus.byte && url.isSpecial)
    }

    private func isDelimiter(_ byte: Byte) -> Bool {
        byte == ASCII.Code.questionMark.byte || byte == ASCII.Code.numberSign.byte || isSolidus(byte)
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

    private mutating func takeUntilDelimiter() -> Range<Int> {
        let start = position
        position = end { !isDelimiter($0) }
        return start..<position
    }

    private mutating func skip(_ code: ASCII.Code) -> Bool {
        guard next == code.byte else { return false }
        position += 1
        return true
    }

    private mutating func skipSolidus() -> Bool {
        guard let next, isSolidus(next) else { return false }
        position += 1
        return true
    }
}

extension WHATWG.URL.Parser {

    private mutating func parseAfterScheme(in context: WHATWG.URL.ParsingContext) throws(WHATWG.URL.Error) {
        let base = context.base.flatMap { $0.scheme == url.scheme ? $0 : nil }
        if url.scheme == .file {
            try parseFile(against: base)
        } else if url.isSpecial {
            if let base, !isAtTwoSolidi {
                try parseRelative(to: base)
            } else {
                try parseSpecialAuthority()
            }
        } else if !skip(.solidus) {
            parseOpaquePath()
        } else if skip(.solidus) {
            try parseAuthority()
        } else {
            parsePath()
        }
    }

    private var isAtTwoSolidi: Bool {
        position + 1 < bytes.count && bytes[position] == ASCII.Code.solidus.byte
            && bytes[position + 1] == ASCII.Code.solidus.byte
    }

    private mutating func parseRelative(to base: WHATWG.URL) throws(WHATWG.URL.Error) {
        guard skipSolidus() else {
            parseRelativePath(to: base)
            return
        }
        guard !skipSolidus() else {
            if url.isSpecial {
                try parseSpecialAuthority()
            } else {
                try parseAuthority()
            }
            return
        }
        url.username = base.username
        url.password = base.password
        url.host = base.host
        url.port = base.port
        parsePath()
    }

    private mutating func parseRelativePath(to base: WHATWG.URL) {
        url = base
        url.fragment = nil
        guard let next else { return }
        guard next != ASCII.Code.questionMark.byte && next != ASCII.Code.numberSign.byte else {
            parseQueryAndFragment()
            return
        }
        url.query = nil
        if url.scheme == .file && isAtDriveLetter {
            url.path = .emptyList
        } else {
            url.path.shorten(scheme: url.scheme)
        }
        parsePath()
    }

    private mutating func parseSpecialAuthority() throws(WHATWG.URL.Error) {
        position = end { isSolidus($0) }
        try parseAuthority()
    }

    private mutating func parseAuthority() throws(WHATWG.URL.Error) {
        let authority = position..<end { !isDelimiter($0) }
        let at = authority.last { bytes[$0] == ASCII.Code.commercialAt.byte }
        if let at {
            let colon = (position..<at).first { bytes[$0] == ASCII.Code.colon.byte } ?? at
            url.username = encode(position..<colon, using: .userinfo)
            url.password = encode(min(colon + 1, at)..<at, using: .userinfo)
            position = at + 1
        }
        let host = takeHost()
        if host.isEmpty && (at != nil || next == ASCII.Code.colon.byte || url.isSpecial) {
            throw .invalidHost(.emptyHostNotAllowed)
        }
        try readHost(host)
        if skip(.colon) {
            try parsePort()
        }
        parsePathStart()
    }

    private mutating func takeHost() -> Range<Int> {
        var isInBrackets = false
        let start = position
        position = end { byte in
            if byte == ASCII.Code.leftBracket.byte {
                isInBrackets = true
            } else if byte == ASCII.Code.rightBracket.byte {
                isInBrackets = false
            }
            return !isDelimiter(byte) && (isInBrackets || byte != ASCII.Code.colon.byte)
        }
        return start..<position
    }

    private mutating func readHost(_ range: Range<Int>) throws(WHATWG.URL.Error) {
        do throws(WHATWG.URL.Host.Error) {
            url.host = try WHATWG.URL.Host(text(range), in: url.isSpecial ? .special : .nonSpecial)
        } catch {
            throw .invalidHost(error)
        }
    }

    private mutating func parsePort() throws(WHATWG.URL.Error) {
        let digits = text(take(while: ASCII.Classification.isDigit))
        if let next, !isDelimiter(next) {
            throw .invalidPort(digits + String(decoding: CollectionOfOne(next), as: UTF8.self))
        }
        guard !digits.isEmpty else { return }
        try readPort(digits)
    }

    private mutating func readPort(_ digits: String) throws(WHATWG.URL.Error) {
        guard let value = UInt16(digits) else { throw .invalidPort(digits) }
        let port = IETF.RFC.`3986`.URI.Port(value)
        url.port = port == WHATWG.URL.Scheme.defaultPort(for: url.scheme) ? nil : port
    }
}

extension WHATWG.URL.Parser {

    private mutating func parseFile(against base: WHATWG.URL?) throws(WHATWG.URL.Error) {
        url.host = .empty
        guard skipSolidus() else {
            if let base {
                parseRelativePath(to: base)
            } else {
                parsePath()
            }
            return
        }
        guard !skipSolidus() else {
            try parseFileHost()
            return
        }
        if let base {
            url.host = base.host
            if !isAtDriveLetter, case .list(let segments) = base.path, let drive = segments.first,
                WHATWG.URL.Path.isNormalizedWindowsDriveLetter(drive)
            {
                url.path = .list([drive])
            }
        }
        parsePath()
    }

    private mutating func parseFileHost() throws(WHATWG.URL.Error) {
        let host = takeUntilDelimiter()
        guard !isDriveLetter(host) else {
            position = host.lowerBound
            parsePath()
            return
        }
        try readFileHost(host)
        parsePathStart()
    }

    private mutating func readFileHost(_ range: Range<Int>) throws(WHATWG.URL.Error) {
        try readHost(range)
        if url.host?.description == "localhost" {
            url.host = .empty
        }
    }

    private func isDriveLetter(_ range: Range<Int>) -> Bool {
        WHATWG.URL.Path.isWindowsDriveLetter(bytes.extracting(range))
    }

    private var isAtDriveLetter: Bool {
        let end = position + 2
        return end <= bytes.count && isDriveLetter(position..<end) && (end == bytes.count || isDelimiter(bytes[end]))
    }
}

extension WHATWG.URL.Parser {

    private mutating func parsePathStart() {
        let isPathNext = next.map { $0 != ASCII.Code.questionMark.byte && $0 != ASCII.Code.numberSign.byte } ?? false
        if url.isSpecial || isPathNext {
            _ = skipSolidus()
            parsePath()
        } else {
            parseQueryAndFragment()
        }
    }

    private mutating func parsePath() {
        readPath { _ in false }
        parseQueryAndFragment()
    }

    private mutating func readPath(keeping isKept: (Byte) -> Bool) {
        var isAtEnd = false
        while !isAtEnd {
            let start = position
            position = end { isKept($0) || !isDelimiter($0) }
            let segment = start..<position
            isAtEnd = !skipSolidus()
            let dots = dots(in: segment)
            if dots == 2 {
                url.path.shorten(scheme: url.scheme)
            }
            if dots == nil {
                url.path.append(read(segment: segment))
            } else if isAtEnd {
                url.path.append("")
            }
        }
    }

    private func read(segment range: Range<Int>) -> String {
        guard url.scheme == .file, url.path == .emptyList, isDriveLetter(range) else {
            return encode(range, using: .path)
        }
        return text(range.lowerBound..<range.lowerBound + 1) + ":"
    }

    private func dots(in segment: Range<Int>) -> Int? {
        var count = 0
        var index = segment.lowerBound
        while index < segment.upperBound {
            if bytes[index] == ASCII.Code.period.byte {
                index += 1
            } else if segment.upperBound - index >= 3, bytes[index] == ASCII.Code.percentSign.byte,
                ASCII.Hexadecimal.value(bytes[index + 1]) == 0x2, ASCII.Hexadecimal.value(bytes[index + 2]) == 0xE
            {
                index += 3
            } else {
                return nil
            }
            count += 1
        }
        return count == 1 || count == 2 ? count : nil
    }

    private mutating func parseOpaquePath() {
        let path = take { $0 != ASCII.Code.questionMark.byte && $0 != ASCII.Code.numberSign.byte }
        let isSpaceLast = next != nil && !path.isEmpty && bytes[path.upperBound - 1] == ASCII.Code.sp.byte
        let text = encode(isSpaceLast ? path.dropLast() : path, using: .control)
        url.path = .opaque(isSpaceLast ? text + "%20" : text)
        parseQueryAndFragment()
    }

    private mutating func parseQueryAndFragment() {
        if skip(.questionMark) {
            let query = take { $0 != ASCII.Code.numberSign.byte }
            readQuery(query)
        }
        if skip(.numberSign) {
            url.fragment = encode(position..<bytes.count, using: .fragment)
        }
    }

    private mutating func readQuery(_ range: Range<Int>) {
        url.query = encode(range, using: url.isSpecial ? .specialQuery : .query)
    }
}

extension WHATWG.URL.Parser {

    static func set(_ part: Part, of url: WHATWG.URL, to bytes: Swift::Span<Byte>) -> WHATWG.URL {
        var parser = Self(bytes, at: 0, url)
        do throws(WHATWG.URL.Error) {
            try parser.set(part)
        } catch {
            return parser.url
        }
        return parser.url
    }

    static func path(_ bytes: Swift::Span<Byte>) -> WHATWG.URL.Path {
        var parser = Self(bytes, at: 0, WHATWG.URL(scheme: .http))
        parser.setPath()
        return parser.url.path
    }

    private mutating func set(_ part: Part) throws(WHATWG.URL.Error) {
        switch part {
        case .scheme:
            setScheme()

        case .host:
            try setHost(andPort: true)

        case .hostname:
            try setHost(andPort: false)

        case .port:
            try setPort()

        case .path:
            setPath()

        case .query:
            let query = bytes.indices
            readQuery(query)

        case .fragment:
            url.fragment = encode(bytes.indices, using: .fragment)
        }
    }

    private mutating func setScheme() {
        let range = take(while: WHATWG.URL.Scheme.isCharacter)
        let name = bytes.extracting(range)
        guard WHATWG.URL.Scheme.error(in: name) == nil, next == nil || next == ASCII.Code.colon.byte else { return }
        let scheme = WHATWG.URL.Scheme(lowercasing: name)
        let hasAuthority = !url.username.isEmpty || !url.password.isEmpty || url.port != nil
        guard WHATWG.URL.Scheme.isSpecial(scheme) == url.isSpecial, scheme != .file || !hasAuthority,
            url.scheme != .file || url.host != .empty
        else { return }
        url.scheme = scheme
        if url.port == WHATWG.URL.Scheme.defaultPort(for: scheme) {
            url.port = nil
        }
    }

    private mutating func setHost(andPort isWithPort: Bool) throws(WHATWG.URL.Error) {
        guard url.scheme != .file else {
            let host = takeUntilDelimiter()
            try readFileHost(host)
            return
        }
        let host = takeHost()
        let isBeforePort = next == ASCII.Code.colon.byte
        let isBound = url.isSpecial || isBeforePort || !url.username.isEmpty || !url.password.isEmpty || url.port != nil
        if host.isEmpty && isBound {
            throw .invalidHost(.emptyHostNotAllowed)
        }
        if isBeforePort && !isWithPort {
            throw .invalidStructure("A host name has no port")
        }
        try readHost(host)
        if isBeforePort && skip(.colon) {
            try setPort()
        }
    }

    private mutating func setPort() throws(WHATWG.URL.Error) {
        let digits = take(while: ASCII.Classification.isDigit)
        try readPort(text(digits))
    }

    private mutating func setPath() {
        url.path = .emptyList
        if next != nil || url.isSpecial {
            _ = skipSolidus()
            readPath { $0 == ASCII.Code.questionMark.byte || $0 == ASCII.Code.numberSign.byte }
        } else if url.host == nil {
            url.path.append("")
        }
    }
}
