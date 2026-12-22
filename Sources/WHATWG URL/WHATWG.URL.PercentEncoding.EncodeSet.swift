import ASCII

extension WHATWG.URL.PercentEncoding {

    enum EncodeSet {

        case fragment

        case query

        case userinfo
    }
}

extension WHATWG.URL.PercentEncoding.EncodeSet {
    func shouldEncode(_ char: Character) -> Bool {
        let firstByte = char.utf8[char.utf8.startIndex]

        if firstByte <= ASCII.Code.us.underlying || firstByte > ASCII.Code.tilde.underlying {
            return true
        }

        switch char {
        case " ", "\"", "<", ">", "`":
            return true

        case "#":
            return self != .userinfo

        case "/", ":", ";", "=", "@", "[", "\\", "]", "^", "|":
            return self == .userinfo

        default:
            return false
        }
    }
}
