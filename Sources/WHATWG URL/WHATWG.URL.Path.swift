import ASCII
public import Byte

extension WHATWG.URL {

    @frozen public enum Path: Hashable {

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
            for field in WHATWG.URL.Fields(input[...], separator: "/") {
                let decoded = WHATWG.URL.PercentEncoding.decode(String(field))

                if decoded == ".." {
                    _ = segments.popLast()
                } else if decoded != "." && (!decoded.isEmpty || segments.isEmpty) {
                    segments.append(decoded)
                }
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

    @discardableResult
    public mutating func shorten(scheme: WHATWG.URL.Scheme) -> Bool {
        guard case .list(let segments) = self, let last = segments.last else { return false }
        if scheme.value == "file" && segments.count == 1 && Self.isWindowsDriveLetter(last) {
            return false
        }
        removeLast()
        return true
    }

    mutating func removeLast() {
        switch self {
        case .opaque:
            break

        case .list(var segments):
            self = .list([])
            _ = segments.popLast()
            self = .list(segments)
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

    private static func isWindowsDriveLetter(_ segment: String) -> Bool {
        let bytes = segment.utf8.lazy.map(Byte.init(bitPattern:))
        guard bytes.count == 2, let letter = bytes.first, let mark = bytes.last else { return false }
        return ASCII.Classification.isLetter(letter)
            && (mark == ASCII.Code.colon.byte || mark == ASCII.Code.verticalLine.byte)
    }
}
