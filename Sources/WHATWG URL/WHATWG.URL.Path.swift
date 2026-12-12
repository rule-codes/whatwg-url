public import Byte

extension WHATWG.URL {

    @frozen public enum Path: Hashable, Sendable {

        case opaque(String)

        case list([String])
    }
}

extension WHATWG.URL.Path {

    public init<Bytes: Swift::Collection>(
        ascii bytes: Bytes,
        in context: WHATWG.URL.Path.Context
    ) throws(Error) where Bytes.Element == Byte {
        let input = String(decoding: bytes, as: UTF8.self)

        if context.kind == .opaque {

            let decoded = WHATWG.URL.PercentEncoding.decode(input)
            self = .opaque(decoded)
        } else {

            var segments: [String] = []

            var start = input.startIndex
            while true {
                let end = input[start...].firstIndex(of: "/") ?? input.endIndex
                let decoded = WHATWG.URL.PercentEncoding.decode(String(input[start..<end]))

                if decoded == ".." {
                    if !segments.isEmpty {
                        segments.removeLast()
                    }
                } else if decoded != "." && (!decoded.isEmpty || segments.isEmpty) {
                    segments.append(decoded)
                }

                guard end < input.endIndex else { break }
                start = input.index(after: end)
            }

            self = .list(segments)
        }
    }
}

extension WHATWG.URL.Path: CustomStringConvertible {

    public var description: String {
        switch self {
        case .opaque(let segment):
            return segment

        case .list(let segments):
            guard !segments.isEmpty else { return "" }
            return segments.map { "/" + $0 }.joined()
        }
    }
}

extension WHATWG.URL.Path {

    public static var emptyList: Self {
        .list([])
    }

    public static var emptyOpaque: Self {
        .opaque("")
    }

    public var isEmpty: Bool {
        switch self {
        case .opaque(let segment):
            return segment.isEmpty

        case .list(let segments):
            return segments.isEmpty
        }
    }

    @discardableResult
    public mutating func shorten(scheme: WHATWG.URL.Scheme) -> Bool {
        switch self {
        case .opaque:

            return false

        case .list(var segments):

            guard !segments.isEmpty else { return false }

            if scheme.value == "file" && segments.count == 1 {
                if let first = segments.first, isWindowsDriveLetter(first) {
                    return false
                }
            }

            self = .list([])
            segments.removeLast()
            self = .list(segments)
            return true
        }
    }

    public mutating func append(_ segment: String) {
        switch self {
        case .opaque:

            break

        case .list(var segments):
            self = .list([])
            segments.append(segment)
            self = .list(segments)
        }
    }

    private func isWindowsDriveLetter(_ string: String) -> Bool {
        guard string.count == 2 else { return false }
        let chars = Array(string)
        guard chars[0].isASCII, chars[0].isLetter else { return false }
        return chars[1] == ":" || chars[1] == "|"
    }
}
