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

            let couldBeIPv4 = text.allSatisfy { c in
                c.isNumber || c == "." || c == "x" || c == "X" || (c >= "a" && c <= "f")
                    || (c >= "A" && c <= "F")
            }

            if couldBeIPv4, let address = IETF.RFC.`791`.IPv4.Address(whatwgString: text) {
                self = .ipv4(address)
                return
            }

            do throws(WHATWG.URL.Domain.Error) {
                let domain = try WHATWG.URL.Domain(text)
                self = .domain(domain)
            } catch {
                throw .invalidDomain(text)
            }
        } else {

            self = .opaque(text)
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
