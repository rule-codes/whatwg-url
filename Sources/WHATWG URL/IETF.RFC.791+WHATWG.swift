public import IETF_RFC_791

extension IETF.RFC.`791`.IPv4.Address {

    public init?(whatwgString: String) {
        guard let address = Self.whatwg(Substring(whatwgString)) else {
            return nil
        }
        self = address
    }

    static func whatwg(_ string: Substring) -> Self? {
        var numbers = InlineArray<4, UInt32>(repeating: 0)
        var count = 0
        var start = string.startIndex

        while start < string.endIndex {
            let end = string[start...].firstIndex(of: ".") ?? string.endIndex
            if start < end {
                guard count < 4, let number = parseWHATWGNumber(string[start..<end]) else {
                    return nil
                }
                numbers[count] = number
                count += 1
            }
            guard end < string.endIndex else { break }
            start = string.index(after: end)
        }

        return constructFromWHATWGNumbers(numbers, count: count)
    }

    private static func parseWHATWGNumber(_ string: Substring) -> UInt32? {
        guard !string.isEmpty else { return nil }

        let first = string.startIndex
        let second = string.index(after: first)

        if string.count > 2 && string[first] == "0" && (string[second] == "x" || string[second] == "X") {
            return UInt32(string[string.index(after: second)...], radix: 16)
        }

        if string.count > 1 && string[first] == "0" {
            let octal = string[second...]
            guard octal.allSatisfy({ $0 >= "0" && $0 <= "7" }) else {
                return nil
            }
            return UInt32(octal, radix: 8)
        }

        return UInt32(string, radix: 10)
    }

    private static func constructFromWHATWGNumbers(_ numbers: InlineArray<4, UInt32>, count: Int) -> Self? {

        for index in 0..<max(count - 1, 0) {
            guard numbers[index] < 256 else { return nil }
        }

        var address: UInt32 = 0

        switch count {
        case 1:
            address = numbers[0]

        case 2:
            guard numbers[1] < (1 << 24) else { return nil }
            address = (numbers[0] << 24) | numbers[1]

        case 3:
            guard numbers[2] < (1 << 16) else { return nil }
            address = (numbers[0] << 24) | (numbers[1] << 16) | numbers[2]

        case 4:
            guard numbers[3] < 256 else { return nil }
            address = (numbers[0] << 24) | (numbers[1] << 16) | (numbers[2] << 8) | numbers[3]

        default:
            return nil
        }

        return Self(rawValue: address)
    }
}
