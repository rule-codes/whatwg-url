import ASCII
public import Byte
import IETF_RFC_3986
import WHATWG_URL_Form_Encoding

extension WHATWG.URL: CustomStringConvertible {

    public var description: String {

        var output = scheme.value + ":"

        if let host {
            output += "//"

            if !username.isEmpty || !password.isEmpty {
                output += username
                if !password.isEmpty {
                    output += ":" + password
                }
                output += "@"
            }

            output += host.description

            if let port, Scheme.defaultPort(for: scheme) != port {
                output += ":" + String(port.value)
            }
        }

        output += path.description

        if let query {
            output += "?" + query
        }

        if let fragment {
            output += "#" + fragment
        }

        return output
    }
}

extension WHATWG.URL {

    public init<Bytes: Swift::Collection>(
        ascii bytes: Bytes,
        in context: ParsingContext
    ) throws(Error) where Bytes.Element == Byte {
        var array = [Byte](bytes)
        array.removeAll { byte in
            byte == ASCII.Code.tab.byte || byte == ASCII.Code.lf.byte || byte == ASCII.Code.cr.byte
        }
        self = try Self.parse(array.span, in: context)
    }

    private static func text(_ buffer: String) -> String {
        guard !buffer.utf8.allSatisfy({ $0 < 0x80 }) else { return buffer }
        return String(decoding: buffer.utf16.lazy.map { UInt8(truncatingIfNeeded: $0) }, as: UTF8.self)
    }

    private static func parse(
        _ array: borrowing Swift.Span<Byte>,
        in context: ParsingContext
    ) throws(Error) -> WHATWG.URL {
        var url = Builder()
        var state = State.schemeStart
        var buffer = ""
        var atSignSeen = false

        var startIndex = 0
        var endIndex = array.count
        while startIndex < endIndex && array[startIndex].bitPattern <= 0x20 {
            startIndex += 1
        }
        while endIndex > startIndex && array[endIndex - 1].bitPattern <= 0x20 {
            endIndex -= 1
        }

        let trimmed = array.extracting(startIndex..<endIndex)

        guard !trimmed.isEmpty else {

            if let base = context.base {
                return base
            }
            throw .emptyInput
        }

        var pointer = 0

        parsing: while pointer <= trimmed.count {
            let c: Byte? = pointer < trimmed.count ? trimmed[pointer] : nil

            switch state {
            case .schemeStart:
                if let ch = c, ASCII.Classification.isLetter(ch.bitPattern) {
                    buffer.append(Character(UnicodeScalar(ch.bitPattern)).lowercased())
                    state = .scheme
                } else if context.base != nil {
                    state = .noScheme
                    pointer -= 1
                } else {
                    throw .invalidScheme(
                        trimmed.withUnsafeBufferPointer { unsafe String(decoding: $0.lazy.map(\.bitPattern), as: UTF8.self) }
                    )
                }

            case .scheme:
                if let ch = c,
                    ASCII.Classification.isAlphanumeric(ch.bitPattern) || ch == ASCII.Code.plus.byte
                        || ch == ASCII.Code.hyphen.byte || ch == ASCII.Code.period.byte
                {
                    buffer.append(Character(UnicodeScalar(ch.bitPattern)).lowercased())
                } else if c == ASCII.Code.colon.byte {
                    let parsedScheme: Scheme
                    do throws(Scheme.Error) {
                        parsedScheme = try Scheme(buffer)
                    } catch {
                        throw .invalidScheme(buffer)
                    }
                    url.scheme = parsedScheme
                    buffer = ""

                    if Scheme.isSpecial(parsedScheme) {
                        state = .specialAuthoritySlashes
                    } else if trimmed.indices.contains(pointer + 1)
                        && trimmed[pointer + 1] == ASCII.Code.slash.byte
                    {
                        state = .pathOrAuthority
                        pointer += 1
                    } else {
                        state = .opaquePath
                    }
                } else if context.base != nil {

                    buffer = ""
                    pointer = -1
                    state = .noScheme
                } else {
                    throw .invalidScheme(buffer)
                }

            case .noScheme:
                guard let base = context.base else {
                    throw .invalidStructure("No scheme and no base URL")
                }

                url.scheme = base.scheme

                if c == nil {
                    return base
                } else if c == ASCII.Code.slash.byte {

                    url.host = base.host
                    url.port = base.port
                    state = .pathStart
                } else if c == ASCII.Code.questionMark.byte {
                    url.host = base.host
                    url.port = base.port
                    url.path = base.path
                    state = .query
                } else if c == ASCII.Code.numberSign.byte {
                    url.host = base.host
                    url.port = base.port
                    url.path = base.path
                    url.query = base.query
                    state = .fragment
                } else {
                    url.host = base.host
                    url.port = base.port
                    url.path = base.path
                    state = .relativePath
                    pointer -= 1
                }

            case .specialAuthoritySlashes:
                guard
                    c == ASCII.Code.slash.byte && trimmed.indices.contains(pointer + 1)
                        && trimmed[pointer + 1] == ASCII.Code.slash.byte
                else {
                    throw .invalidStructure("Missing // after special scheme")
                }
                state = .authority
                pointer += 1

            case .pathOrAuthority:
                if c == ASCII.Code.slash.byte {
                    state = .authority
                } else {
                    state = .path
                    pointer -= 1
                }

            case .authority:
                if c == ASCII.Code.commercialAt.byte {
                    if atSignSeen {
                        buffer = "%40" + buffer
                    }
                    atSignSeen = true

                    if let colonIndex = buffer.firstIndex(of: ":") {
                        url.username = WHATWG.URL.PercentEncoding.encode(
                            Self.text(String(buffer[..<colonIndex])),
                            using: .userinfo
                        )
                        url.password = WHATWG.URL.PercentEncoding.encode(
                            Self.text(String(buffer[buffer.index(after: colonIndex)...])),
                            using: .userinfo
                        )
                    } else {
                        url.username = WHATWG.URL.PercentEncoding.encode(Self.text(buffer), using: .userinfo)
                    }
                    buffer = ""
                } else if c == nil || c == ASCII.Code.slash.byte
                    || c == ASCII.Code.questionMark.byte || c == ASCII.Code.numberSign.byte
                {
                    pointer -= buffer.count + 1
                    buffer = ""
                    state = .host
                } else if let authorityByte = c {
                    buffer.append(Character(UnicodeScalar(authorityByte.bitPattern)))
                }

            case .host:

                var insideBrackets = false
                while pointer < trimmed.count {
                    let ch = trimmed[pointer]
                    if ch == ASCII.Code.leftSquareBracket.byte {
                        insideBrackets = true
                    } else if ch == ASCII.Code.rightSquareBracket.byte {
                        insideBrackets = false
                    }

                    if !insideBrackets
                        && (ch == ASCII.Code.colon.byte || ch == ASCII.Code.slash.byte
                            || ch == ASCII.Code.questionMark.byte
                            || ch == ASCII.Code.numberSign.byte)
                    {
                        break
                    }
                    buffer.append(Character(UnicodeScalar(ch.bitPattern)))
                    pointer += 1
                }

                let hostContext: Host.Context =
                    url.scheme.map(Scheme.isSpecial) == true ? .special : .nonSpecial
                do throws(Host.Error) {
                    url.host = try Host(ascii: [Byte](utf8: Self.text(buffer)), in: hostContext)
                } catch {
                    throw .invalidHost(error)
                }
                buffer = ""

                if pointer < trimmed.count && trimmed[pointer] == ASCII.Code.colon.byte {
                    state = .port
                } else {
                    state = .pathStart
                    pointer -= 1
                }

            case .port:
                if let ch = c, ASCII.Classification.isDigit(ch.bitPattern) {
                    buffer.append(Character(UnicodeScalar(ch.bitPattern)))
                } else {
                    let endsPort =
                        c == nil || c == ASCII.Code.slash.byte || c == ASCII.Code.questionMark.byte
                        || c == ASCII.Code.numberSign.byte
                        || (c == ASCII.Code.reverseSolidus.byte && url.scheme.map(Scheme.isSpecial) == true)
                    guard endsPort else {
                        if let ch = c { buffer.append(Character(UnicodeScalar(ch.bitPattern))) }
                        throw .invalidPort(Self.text(buffer))
                    }
                    if !buffer.isEmpty {
                        guard let value = UInt16(buffer) else {
                            throw .invalidPort(Self.text(buffer))
                        }

                        let port = IETF.RFC.`3986`.URI.Port(value)
                        if port != url.scheme.flatMap(Scheme.defaultPort) {
                            url.port = port
                        }
                        buffer = ""
                    }
                    state = .pathStart
                    pointer -= 1
                }

            case .pathStart:
                if let scheme = url.scheme, Scheme.isSpecial(scheme) {
                    state = .path
                    if c != ASCII.Code.slash.byte {
                        pointer -= 1
                    }
                } else if c == ASCII.Code.questionMark.byte {
                    state = .query
                } else if c == ASCII.Code.numberSign.byte {
                    state = .fragment
                } else if c != nil {
                    state = .path
                    if c != ASCII.Code.slash.byte {
                        pointer -= 1
                    }
                }

            case .path:
                if c == nil || c == ASCII.Code.slash.byte || c == ASCII.Code.questionMark.byte
                    || c == ASCII.Code.numberSign.byte
                {
                    let decoded = WHATWG.URL.PercentEncoding.decode(Self.text(buffer))
                    if decoded == ".." {
                        url.popPathSegment()
                        if c != ASCII.Code.slash.byte { url.pushPathSegment("") }
                    } else if decoded == "." {
                        if c != ASCII.Code.slash.byte { url.pushPathSegment("") }
                    } else {
                        url.pushPathSegment(decoded)
                    }
                    buffer = ""

                    if c == ASCII.Code.slash.byte {

                    } else if c == ASCII.Code.questionMark.byte {
                        state = .query
                    } else if c == ASCII.Code.numberSign.byte {
                        state = .fragment
                    } else {

                        break parsing
                    }
                } else if let pathByte = c {
                    buffer.append(Character(UnicodeScalar(pathByte.bitPattern)))
                }

            case .relativePath:
                state = .path
                if c != ASCII.Code.slash.byte {
                    url.popPathSegment()
                    pointer -= 1
                }

            case .opaquePath:
                while pointer < trimmed.count {
                    let ch = trimmed[pointer]
                    if ch == ASCII.Code.questionMark.byte || ch == ASCII.Code.numberSign.byte {
                        break
                    }
                    if ch.bitPattern < 0x20 || ch.bitPattern > 0x7E {
                        buffer.append("%")
                        for nibble in [ch.bitPattern >> 4, ch.bitPattern & 0x0F] {
                            let digit = WHATWG.Form_URL_Encoded.PercentEncoding.hexDigit(nibble)
                            buffer.append(Character(UnicodeScalar(digit)))
                        }
                    } else {
                        buffer.append(Character(UnicodeScalar(ch.bitPattern)))
                    }
                    pointer += 1
                }

                url.path = .opaque(buffer)
                buffer = ""

                guard pointer < trimmed.count else {

                    break parsing
                }
                let ch = trimmed[pointer]
                if ch == ASCII.Code.questionMark.byte {
                    state = .query
                } else if ch == ASCII.Code.numberSign.byte {
                    state = .fragment
                }

            case .query:
                while pointer < trimmed.count {
                    let ch = trimmed[pointer]
                    if ch == ASCII.Code.numberSign.byte {
                        break
                    }
                    buffer.append(Character(UnicodeScalar(ch.bitPattern)))
                    pointer += 1
                }

                url.query = WHATWG.URL.PercentEncoding.encode(Self.text(buffer), using: .query)
                buffer = ""

                guard pointer < trimmed.count && trimmed[pointer] == ASCII.Code.numberSign.byte else {

                    break parsing
                }
                state = .fragment

            case .fragment:
                while pointer < trimmed.count {
                    buffer.append(Character(UnicodeScalar(trimmed[pointer].bitPattern)))
                    pointer += 1
                }

                url.fragment = WHATWG.URL.PercentEncoding.encode(Self.text(buffer), using: .fragment)
                buffer = ""

                break parsing
            }

            pointer += 1
        }

        return try url.build()
    }
}

extension WHATWG.URL {

    public init(_ string: some StringProtocol, base: WHATWG.URL? = nil) throws(Error) {
        let text = String(string)
        let context = ParsingContext(base: base)
        self = try text.utf8.span.bytes { bytes throws(Error) in
            try Self.parse(bytes, in: context)
        }
    }

    public init?(parsing string: some StringProtocol, base: WHATWG.URL? = nil) {
        do throws(Error) {
            try self.init(string, base: base)
        } catch {
            return nil
        }
    }
}
