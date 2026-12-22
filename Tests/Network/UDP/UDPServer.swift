import IPC
import Testing
import Event
import Platform

@testable import Network

extension NetworkTests {

    @Test("UDP.Server")
    func udpServer() async throws {
        let ready = Condition()

        let fiveBytes: [UInt8] = [0, 1, 2, 3, 4]

        let server = Task {
            do {
                let server = try UDP.Server(host: "127.0.0.1", port: 8000)
                await server.onData { datagram in
                    await #expect(throws: Never.self) {
                        let isExpected = matches(datagram.bytes, fiveBytes)
                        #expect(isExpected)
                        let socket = try UDP.Socket()
                        let sent = try await socket.send(
                            datagram.bytes.span,
                            to: datagram.from)
                        #expect(sent == 5)
                    }
                }
                try await server.bind()
                await ready.notify()
                try await server.start()
            } catch {
                // fixes build failure
                #expect(throws: Never.self) {
                    throw error
                }
            }
        }

        let client = Task {
            await #expect(throws: Never.self) {
                let server = try Socket.Address("127.0.0.1", port: 8000)
                let socket = try UDP.Socket()

                await ready.wait()

                let sent = try await socket.send(
                    fiveBytes.span,
                    to: server)
                #expect(sent == 5)

                var data = UniqueArray<UInt8>(repeating: 0, count: 5)
                let (received, _) = try await socket.receive(into: &data)
                #expect(received == 5)
                let isExpected = matches(data, fiveBytes)
                #expect(isExpected)
            }
        }

        await client.value
        server.cancel()
        await server.value
    }

    @Test("UDP.Server chained api calls")
    func udpServerChainedAPICalls() async throws {
        let address = try await UDP.Server(host: "127.0.0.1", port: 8001)
            .onData { _ in }
            .onError { _ in }
            .address

        #expect(address == "127.0.0.1:8001")
    }

    @Test("UDP.Server stop terminates the receive loop")
    func udpServerStop() async throws {
        let server = try UDP.Server(host: "127.0.0.1", port: 8002)
        try await server.bind()

        let loop = Task { await server.startAsync() }
        await server.stop()

        let finished = await completes(within: .seconds(2)) {
            await loop.value
        }
        #expect(finished)
    }
}
