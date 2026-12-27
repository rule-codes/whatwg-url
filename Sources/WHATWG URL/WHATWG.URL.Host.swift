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

        if text.utf8.first == ASCII.Character.Graphic.leftBracket {
            guard text.utf8.last == ASCII.Character.Graphic.rightBracket else {
                throw .ipv6BracketMismatch
            }
            guard let address = IETF.RFC.`4291`.IPv6.Address(whatwgString: text) else {
                throw .invalidIPv6Address(text)
            }
            self = .ipv6(address)
            return
        }

        if context.kind == .special {
            let decoded = WHATWG.URL.PercentEncoding.decode(text)

            if IETF.RFC.`791`.IPv4.Address.ends(inNumber: decoded) {
                guard let address = IETF.RFC.`791`.IPv4.Address(whatwgString: decoded) else {
                    throw .invalidIPv4Address(text)
                }
                self = .ipv4(address)
                return
            }

            do throws(WHATWG.URL.Domain.Error) {
                self = .domain(try WHATWG.URL.Domain(decoded))
            } catch {
                throw .invalidDomain(text)
            }
        } else {
            if let forbidden = text.utf8.first(where: Self.isForbidden) {
                throw .forbiddenHostCodePoint(Character(UnicodeScalar(forbidden)))
            }
            self = .opaque(WHATWG.URL.PercentEncoding.encode(text.utf8, using: .control))
        }
    }

    private static func isForbidden(_ byte: UInt8) -> Bool {
        switch byte {
        case 0x00, 0x09, 0x0A, 0x0D, 0x20, 0x23, 0x2F, 0x3A, 0x3C, 0x3E, 0x3F, 0x40, 0x5B...0x5E, 0x7C:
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
