import Event
import Platform
import Testing

@testable import Network

private func makeMockDNSServer() throws -> (UDP.Socket, Socket.Address) {
    let socket = try UDP.Socket()
    try socket.bind(to: try Socket.Address("127.0.0.1", port: 0))
    guard let address = socket.selfAddress else {
        throw Socket.Error.invalidArgument
    }
    return (socket, address)
}

private func makeMockDNSResponse(
    to request: borrowing UniqueArray<UInt8>,
    count: Int,
    id: UInt16? = nil,
    flags: (first: UInt8, second: UInt8) = (0x81, 0x80)
) -> [UInt8] {
    let identifier = id ?? UInt16(request[0]) << 8 | UInt16(request[1])
    var response: [UInt8] = [
        UInt8(truncatingIfNeeded: identifier >> 8),
        UInt8(truncatingIfNeeded: identifier),
        flags.first, flags.second,
        0x00, 0x01,
        0x00, 0x01,
        0x00, 0x00,
        0x00, 0x00
    ]
    for index in 12..<count {
        response.append(request[index])
    }
    response += [
        0xc0, 0x0c,
        0x00, 0x01,
        0x00, 0x01,
        0x00, 0x00, 0x01, 0x2c,
        0x00, 0x04,
        127, 0, 0, 1
    ]
    return response
}

private func serveMockDNS(
    _ socket: UDP.Socket,
    response: ((borrowing UniqueArray<UInt8>, Int) -> [UInt8])? = nil
) async {
    defer { try? socket.close() }
    while true {
        do {
            var request = UniqueArray<UInt8>(repeating: 0, count: 512)
            let (count, from) = try await socket.receive(into: &request)
            let bytes = response?(request, count)
                ?? makeMockDNSResponse(to: request, count: count)
            _ = try await socket.send(bytes.span, to: from)
        } catch EventError.terminated, EventError.cancelled {
            return
        } catch {
            Issue.record("mock DNS server failed: \(error)")
            return
        }
    }
}

extension NetworkTests {

    @Test("DNS.makeRequest(query:)")
    func dnsMakeRequest() async throws {
        let (server, address) = try makeMockDNSServer()

        let serverTask = Task {
            await serveMockDNS(server)
        }

        let clientTask = Task {
            do {
                let query = Message(domain: "dns.swiftstack.io", type: .a)
                let response = try await DNS.makeRequest(
                    query: query,
                    server: address)

                #expect(response.answer.count == 1)

                for answer in response.answer {
                    #expect(answer.name == "dns.swiftstack.io")
                    #expect(answer.ttl > 0)
                    #expect(answer.data == .a(.init(127, 0, 0, 1)))
                }

                #expect(response.authority == [])
                #expect(response.additional == [])
            } catch {
                Issue.record("\(error)")
            }
        }

        await clientTask.value
        serverTask.cancel()
        await serverTask.value
    }

    @Test("DNS.resolve(domain:)")
    func dnsResolve() async throws {
        let (server, address) = try makeMockDNSServer()

        let serverTask = Task {
            await serveMockDNS(server)
        }

        let clientTask = Task {
            do {
                let addresses = try await DNS.resolve(
                    domain: "dns.swiftstack.io",
                    server: address)
                #expect(addresses.count == 1)
                #expect(addresses.first == .v4(.init(127, 0, 0, 1)))
            } catch {
                Issue.record("\(error)")
            }
        }

        await clientTask.value
        serverTask.cancel()
        await serverTask.value
    }

    @Test("DNS.makeRequest rejects a mismatched id")
    func dnsRejectsMismatchedID() async throws {
        let (server, address) = try makeMockDNSServer()
        let serverTask = Task {
            await serveMockDNS(server) { request, count in
                makeMockDNSResponse(to: request, count: count, id: 0xFFFF)
            }
        }

        await #expect(throws: DNS.Error.invalidMessage) {
            let query = Message(domain: "dns.swiftstack.io", type: .a)
            _ = try await DNS.makeRequest(query: query, server: address)
        }

        serverTask.cancel()
        await serverTask.value
    }

    @Test("DNS.makeRequest rejects a truncated response")
    func dnsRejectsTruncatedResponse() async throws {
        let (server, address) = try makeMockDNSServer()
        let serverTask = Task {
            await serveMockDNS(server) { request, count in
                makeMockDNSResponse(
                    to: request,
                    count: count,
                    flags: (0x83, 0x80))
            }
        }

        await #expect(throws: DNS.Error.truncated) {
            let query = Message(domain: "dns.swiftstack.io", type: .a)
            _ = try await DNS.makeRequest(query: query, server: address)
        }

        serverTask.cancel()
        await serverTask.value
    }

    @Test("DNS.makeRequest rejects a failed response code")
    func dnsRejectsFailedResponseCode() async throws {
        let (server, address) = try makeMockDNSServer()
        let serverTask = Task {
            await serveMockDNS(server) { request, count in
                makeMockDNSResponse(
                    to: request,
                    count: count,
                    flags: (0x81, 0x83))
            }
        }

        await #expect(throws: DNS.Error.invalidResponseCode) {
            let query = Message(domain: "dns.swiftstack.io", type: .a)
            _ = try await DNS.makeRequest(query: query, server: address)
        }

        serverTask.cancel()
        await serverTask.value
    }

    @Test("DNS cache separates keys and expires")
    func dnsCacheKeys() {
        let cache = DNS.Cache()
        let now = ContinuousClock.now
        let key = DNS.Cache.Key(domain: "example.com", type: 1, server: nil)
        cache.insert([.v4(.init(127, 0, 0, 1))], for: key, ttl: 60, at: now)

        #expect(cache.value(for: key, at: now)?.count == 1)
        #expect(cache.value(
            for: .init(domain: "example.com", type: 28, server: nil),
            at: now) == nil)
        #expect(cache.value(
            for: .init(domain: "example.com", type: 1, server: "other"),
            at: now) == nil)
        #expect(cache.value(for: key, at: now + .seconds(61)) == nil)
    }

    @Test("DNS cache does not store empty results")
    func dnsCacheEmpty() {
        let cache = DNS.Cache()
        let now = ContinuousClock.now
        let key = DNS.Cache.Key(domain: "empty.com", type: 1, server: nil)
        cache.insert([], for: key, ttl: 60, at: now)
        #expect(cache.value(for: key, at: now) == nil)
    }
}
