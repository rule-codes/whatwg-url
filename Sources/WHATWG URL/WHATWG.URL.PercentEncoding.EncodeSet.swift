import ASCII

extension WHATWG.URL.PercentEncoding {

    enum EncodeSet {

        case control

        case fragment

        case query

        case userinfo
    }
}

extension WHATWG.URL.PercentEncoding.EncodeSet {
    func shouldEncode(_ byte: UInt8) -> Bool {
        switch byte {
        case ASCII.SPACE.sp, ASCII.Character.Graphic.quotationMark, ASCII.Character.Graphic.lessThanSign,
            ASCII.Character.Graphic.greaterThanSign, ASCII.Character.Graphic.leftSingleQuotationMark:
            return self != .control

        case ASCII.Character.Graphic.numberSign:
            return self == .fragment

        case ASCII.Character.Graphic.solidus, ASCII.Character.Graphic.colon, ASCII.Character.Graphic.semicolon,
            ASCII.Character.Graphic.equalsSign, ASCII.Character.Graphic.commercialAt,
            ASCII.Character.Graphic.leftBracket, ASCII.Character.Graphic.reverseSolidus,
            ASCII.Character.Graphic.rightBracket, ASCII.Character.Graphic.circumflexAccent,
            ASCII.Character.Graphic.verticalLine:
            return self == .userinfo

        default:
            return !ASCII.Classification.isPrintable(byte)
        }
    }
}
