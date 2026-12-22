import Byte
public import IETF_RFC_4291
import IETF_RFC_791

extension IETF.RFC.`4291`.IPv6.Address {

    public init?(whatwgString: String) {
        var input = Substring(whatwgString)

        if input.hasPrefix("[") && input.hasSuffix("]") {
            input = input.dropFirst().dropLast()
        }

        if let percentIndex = input.firstIndex(of: "%") {
            input = input[..<percentIndex]
        }

        guard let addr = Self.parseRFC4291(input) else {
            return nil
        }

        self = addr
    }

    private static func parseRFC4291(_ string: Substring) -> Self? {

        if let colonIndex = string.lastIndex(of: ":"),
            string[string.index(after: colonIndex)...].contains(".")
        {
            return parseIPv4Embedded(string)
        }

        var pieces = InlineArray<8, UInt16>(repeating: 0)
        var count = 0
        var compression: Int?
        var skipEmpty = false
        var start = string.startIndex

        while true {
            let end = string[start...].firstIndex(of: ":") ?? string.endIndex
            let part = string[start..<end]

            if part.isEmpty && compression == nil {
                compression = count
                skipEmpty = true
            } else if part.isEmpty && skipEmpty {
            } else {
                skipEmpty = false
                guard !part.isEmpty, count < 8, let piece = UInt16(part, radix: 16), part.count <= 4 else {
                    return nil
                }
                pieces[count] = piece
                count += 1
            }

            guard end < string.endIndex else { break }
            start = string.index(after: end)
        }

        guard let compression else {
            return count == 8 ? Self(pieces) : nil
        }

        guard count < 8 else { return nil }

        let zerosCount = 8 - count
        var index = 7
        while index >= compression + zerosCount {
            pieces[index] = pieces[index - zerosCount]
            index -= 1
        }
        while index >= compression {
            pieces[index] = 0
            index -= 1
        }

        return Self(pieces)
    }

    private static func parseIPv4Embedded(_ string: Substring) -> Self? {
        guard let lastColon = string.lastIndex(of: ":") else {
            return nil
        }

        let ipv6Part = string[..<lastColon]

        guard let ipv4 = IETF.RFC.`791`.IPv4.Address.whatwg(string[string.index(after: lastColon)...]) else {
            return nil
        }

        var nonEmptyParts = 0
        var start = ipv6Part.startIndex
        while true {
            let end = ipv6Part[start...].firstIndex(of: ":") ?? ipv6Part.endIndex
            if start < end {
                nonEmptyParts += 1
            }
            guard end < ipv6Part.endIndex else { break }
            start = ipv6Part.index(after: end)
        }

        var pieces = InlineArray<8, UInt16>(repeating: 0)
        var count = 0
        var compressionSeen = false
        start = ipv6Part.startIndex

        while true {
            let end = ipv6Part[start...].firstIndex(of: ":") ?? ipv6Part.endIndex
            let part = ipv6Part[start..<end]

            if part.isEmpty {
                if !compressionSeen {

                    compressionSeen = true
                    let zerosCount = 6 - count - (nonEmptyParts - count)
                    if zerosCount > 0 {
                        count += zerosCount
                    }
                }

            } else {
                guard count < 6, let piece = UInt16(part, radix: 16), part.count <= 4 else {
                    return nil
                }
                pieces[count] = piece
                count += 1
            }

            guard end < ipv6Part.endIndex else { break }
            start = ipv6Part.index(after: end)
        }

        guard count == 6 else { return nil }

        let octets = ipv4.octets
        pieces[6] = UInt16(octets.0.bitPattern) << 8 | UInt16(octets.1.bitPattern)
        pieces[7] = UInt16(octets.2.bitPattern) << 8 | UInt16(octets.3.bitPattern)

        return Self(pieces)
    }

    private init(_ pieces: InlineArray<8, UInt16>) {
        self.init(
            pieces[0],
            pieces[1],
            pieces[2],
            pieces[3],
            pieces[4],
            pieces[5],
            pieces[6],
            pieces[7]
        )
    }
}
