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
        let text = String(decoding: bytes, as: UTF8.self)
        switch context.kind {
        case .opaque:
            self = .opaque(WHATWG.URL.PercentEncoding.encode(text, using: .control))

        case .list:
            self = text.utf8.span.bytes { WHATWG.URL.Parser.path($0) }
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
        if scheme == .file && segments.count == 1 && Self.isNormalizedWindowsDriveLetter(last) {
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

    static func isNormalizedWindowsDriveLetter(_ segment: String) -> Bool {
        segment.utf8.span.bytes { isWindowsDriveLetter($0) } && segment.utf8.last == ASCII.Code.colon.byte.bitPattern
    }

    static func isWindowsDriveLetter(_ bytes: borrowing Swift::Span<Byte>) -> Bool {
        bytes.count == 2 && ASCII.Classification.isLetter(bytes[0])
            && (bytes[1] == ASCII.Code.colon.byte || bytes[1] == ASCII.Code.verticalLine.byte)
    }
}
