import ASCII
import Byte

extension WHATWG.URL.PercentEncoding {

    enum EncodeSet {

        case control

        case fragment

        case query

        case specialQuery

        case userinfo
    }
}

extension WHATWG.URL.PercentEncoding.EncodeSet {
    func shouldEncode(_ byte: Byte) -> Bool {
        switch byte {
        case ASCII.Code.sp.byte, ASCII.Code.quotationMark.byte, ASCII.Code.lessThanSign.byte,
            ASCII.Code.greaterThanSign.byte:
            return self != .control

        case ASCII.Code.leftSingleQuotationMark.byte:
            return self == .fragment || self == .userinfo

        case ASCII.Code.numberSign.byte:
            return self == .query || self == .specialQuery || self == .userinfo

        case ASCII.Code.apostrophe.byte:
            return self == .specialQuery

        case ASCII.Code.questionMark.byte, ASCII.Code.leftBrace.byte,
            ASCII.Code.rightBrace.byte:
            return self == .userinfo

        case ASCII.Code.solidus.byte, ASCII.Code.colon.byte, ASCII.Code.semicolon.byte,
            ASCII.Code.equalsSign.byte, ASCII.Code.commercialAt.byte,
            ASCII.Code.leftBracket.byte, ASCII.Code.reverseSolidus.byte,
            ASCII.Code.rightBracket.byte, ASCII.Code.circumflexAccent.byte,
            ASCII.Code.verticalLine.byte:
            return self == .userinfo

        default:
            return !ASCII.Classification.isPrintable(byte)
        }
    }
}
