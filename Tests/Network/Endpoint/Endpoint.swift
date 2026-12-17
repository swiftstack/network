import Testing
@testable import Network

extension NetworkTests {

    @Test("Endpoint rawValue round trips")
    func endpointRawValueRoundTrips() throws {
        let ipv4 = Endpoint.host("127.0.0.1", port: 8080)
        #expect(ipv4.rawValue == "127.0.0.1:8080")
        #expect(Endpoint(rawValue: ipv4.rawValue)?.rawValue == ipv4.rawValue)

        let ipv6 = Endpoint.host("::1", port: 443)
        #expect(ipv6.rawValue == "[::1]:443")
        #expect(Endpoint(rawValue: ipv6.rawValue)?.rawValue == ipv6.rawValue)

        let name = Endpoint.host("example.com", port: 80)
        #expect(name.rawValue == "example.com:80")
        #expect(Endpoint(rawValue: name.rawValue)?.rawValue == name.rawValue)

        let unix = Endpoint.unix(path: "/tmp/network.socket")
        #expect(unix.rawValue == "/tmp/network.socket")
        #expect(Endpoint(rawValue: unix.rawValue)?.rawValue == unix.rawValue)
    }

    @Test("Endpoint rejects invalid raw values")
    func endpointRejectsInvalidRawValues() {
        #expect(Endpoint(rawValue: "") == nil)
        #expect(Endpoint(rawValue: "example.com") == nil)
        #expect(Endpoint(rawValue: ":80") == nil)
        #expect(Endpoint(rawValue: "example.com:") == nil)
        #expect(Endpoint(rawValue: "example.com:not-a-port") == nil)
        #expect(Endpoint(rawValue: "[::1]") == nil)
        #expect(Endpoint(rawValue: "[::1]:") == nil)
        #expect(Endpoint(rawValue: "[example.com]:80") == nil)
    }
}
