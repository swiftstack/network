import Testing
@testable import Network

extension NetworkTests {

    @Test("IPv4")
    func ipV4() async throws {
        let ip4 = IPv4(127, 0, 0, 1)
        #expect(ip4.description == "127.0.0.1")
    }

    @Test("IPv6")
    func ipV6() async throws {
        let ip6 = IPv6(0, 0, 0, 0, 0, 0, 0, 1)
        #expect(ip6.description == "::1")
    }

    @Test("IPAddress")
    func ipAddress() async throws {
        let _: IPAddress = .v4(IPv4(127, 0, 0, 1))
        let _: IPAddress = .v6(IPv6(0, 0, 0, 0, 0, 0, 0, 1))
    }
}
