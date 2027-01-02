import ASCII
public import Byte
public import IETF_RFC_4291
public import IETF_RFC_791

extension WHATWG.URL {

    @frozen public enum Host: Hashable {

        case domain(WHATWG.URL.Domain)

        case ipv4(IETF.RFC.`791`.IPv4.Address)

        case ipv6(IETF.RFC.`4291`.IPv6.Address)

        case opaque(String)

        case empty
    }
}

extension WHATWG.URL.Host {

    public init<Bytes: Swift::Collection>(
        ascii bytes: Bytes,
        in context: Context
    ) throws(Error) where Bytes.Element == Byte {
        try self.init(String(decoding: bytes, as: UTF8.self), in: context)
    }

    init(_ text: String, in context: Context) throws(Error) {
        guard !text.isEmpty else {
            self = .empty
            return
        }

        let bytes = text.utf8.lazy.map(Byte.init(bitPattern:))
        if bytes.first == ASCII.Code.leftBracket.byte {
            guard bytes.last == ASCII.Code.rightBracket.byte else {
                throw .ipv6BracketMismatch
            }
            guard let address = IETF.RFC.`4291`.IPv6.Address(whatwgString: text) else {
                throw .invalidIPv6Address(text)
            }
            self = .ipv6(address)
            return
        }

        if context.kind == .special {
            let domain: WHATWG.URL.Domain
            do throws(WHATWG.URL.Domain.Error) {
                domain = try WHATWG.URL.Domain(WHATWG.URL.PercentEncoding.decode(text))
            } catch {
                throw .invalidDomain(text)
            }
            guard IETF.RFC.`791`.IPv4.Address.ends(inNumber: domain.rawValue) else {
                self = .domain(domain)
                return
            }
            guard let address = IETF.RFC.`791`.IPv4.Address(whatwgString: domain.rawValue) else {
                throw .invalidIPv4Address(text)
            }
            self = .ipv4(address)
        } else {
            if let forbidden = bytes.first(where: Self.isForbidden) {
                throw .forbiddenHostCodePoint(Character(UnicodeScalar(forbidden.bitPattern)))
            }
            self = .opaque(WHATWG.URL.PercentEncoding.encode(text, using: .control))
        }
    }

    static func isForbidden(_ byte: Byte) -> Bool {
        switch byte {
        case ASCII.Code.nul.byte, ASCII.Code.tab.byte, ASCII.Code.lf.byte, ASCII.Code.cr.byte, ASCII.Code.sp.byte,
            ASCII.Code.numberSign.byte, ASCII.Code.solidus.byte, ASCII.Code.colon.byte, ASCII.Code.lessThanSign.byte,
            ASCII.Code.greaterThanSign.byte, ASCII.Code.questionMark.byte, ASCII.Code.commercialAt.byte,
            ASCII.Code.leftBracket.byte, ASCII.Code.reverseSolidus.byte, ASCII.Code.rightBracket.byte,
            ASCII.Code.circumflexAccent.byte, ASCII.Code.verticalLine.byte:
            return true

        default:
            return false
        }
    }
}

extension WHATWG.URL.Host: CustomStringConvertible {

    public var description: String {
        switch self {
        case .domain(let domain):
            return domain.description

        case .ipv4(let address):
            return address.description

        case .ipv6(let address):
            return "[" + address.description + "]"

        case .opaque(let host):
            return host

        case .empty:
            return ""
        }
    }
}
