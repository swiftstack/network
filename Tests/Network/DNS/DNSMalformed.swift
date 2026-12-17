import Testing
@testable import Network

extension NetworkTests {

    @Test("DNS rejects a truncated header")
    func dnsRejectsTruncatedHeader() async throws {
        let bytes = [UInt8](repeating: 0, count: 11)
        #expect(throws: DNS.Error.self) {
            _ = try Message(from: bytes.span)
        }
    }

    @Test("DNS rejects a truncated name")
    func dnsRejectsTruncatedName() async throws {
        let bytes: [UInt8] = [
            0, 0, 0x01, 0x00, 0, 1, 0, 0, 0, 0, 0, 0,
            0x03, 0x61, 0x62,
        ]
        #expect(throws: DNS.Error.self) {
            _ = try Message(from: bytes.span)
        }
    }

    @Test("DNS rejects a self-referencing name pointer")
    func dnsRejectsSelfReferencingNamePointer() async throws {
        let bytes: [UInt8] = [
            0, 0, 0x01, 0x00, 0, 1, 0, 0, 0, 0, 0, 0,
            0xc0, 0x0c,
        ]
        #expect(throws: DNS.Error.self) {
            _ = try Message(from: bytes.span)
        }
    }

    @Test("DNS rejects a truncated compression pointer")
    func dnsRejectsTruncatedCompressionPointer() async throws {
        let bytes: [UInt8] = [
            0, 0, 0x01, 0x00, 0, 1, 0, 0, 0, 0, 0, 0,
            0xc0,
        ]
        #expect(throws: DNS.Error.self) {
            _ = try Message(from: bytes.span)
        }
    }

    @Test("DNS rejects a truncated resource record")
    func dnsRejectsTruncatedResourceRecord() async throws {
        let bytes: [UInt8] = [
            0, 0, 0x81, 0x80, 0, 0, 0, 1, 0, 0, 0, 0,
        ]
        #expect(throws: DNS.Error.self) {
            _ = try Message(from: bytes.span)
        }
    }
}
