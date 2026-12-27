import IETF_RFC_791
import Testing
import WHATWG_URL

@Suite
struct `IETF.RFC.791+WHATWG Tests` {

    @Test(arguments: [
        ("0", 0),
        ("4294967295", 0xFFFF_FFFF),
        ("1.16777215", 0x01FF_FFFF),
        ("1.2.65535", 0x0102_FFFF),
        ("1.2.3.255", 0x0102_03FF),
        ("255.255.255.255", 0xFFFF_FFFF),
        ("0x7f.1", 0x7F00_0001),
        ("0XFF", 0xFF),
        ("017.010", 0x0F00_0008),
        ("1.2.3.4.", 0x0102_0304),
        ("0x", 0),
    ])
    func `the last number fills the octets that are left`(text: String, value: UInt32) {
        #expect(IETF.RFC.`791`.IPv4.Address(whatwgString: text)?.rawValue == value)
    }

    @Test(arguments: [
        "", ".", "4294967296", "1.16777216", "1.2.65536", "1.2.3.256", "256.1", "1.256.1", "1.2.3.4.5",
        "08", "0xg", "a", "+1", "-1", "0x+1", "0+7", "é",
    ])
    func `a number that is too large or no number is no address`(text: String) {
        #expect(IETF.RFC.`791`.IPv4.Address(whatwgString: text) == nil)
    }
}
