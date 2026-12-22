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
    count: Int
) -> [UInt8] {
    var response: [UInt8] = [
        request[0], request[1],
        0x81, 0x80,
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

private func serveMockDNS(_ socket: UDP.Socket) async {
    defer { try? socket.close() }
    while true {
        do {
            var request = UniqueArray<UInt8>(repeating: 0, count: 512)
            let (count, from) = try await socket.receive(into: &request)
            let response = makeMockDNSResponse(to: request, count: count)
            _ = try await socket.send(response.span, to: from)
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
}
