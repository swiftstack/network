import IPC
import Testing
import Event
import Platform

@testable import Network

extension NetworkTests {

    @Test("TCP.Server")
    func tcpServer() async throws {
        let ready = Condition()

        let fiveBytes: [UInt8] = [0, 1, 2, 3, 4]

        let server = Task {
            do {
                let server = try TCP.Server(host: "127.0.0.1", port: 5000)
                await server.onClient { socket in
                    do {
                        var buffer = UniqueArray<UInt8>(
                            repeating: 0,
                            count: fiveBytes.count)
                        let received = try await socket.receive(into: &buffer)
                        #expect(received == fiveBytes.count)
                        let isExpected = matches(buffer, fiveBytes)
                        #expect(isExpected)
                        #expect(try await socket.send(buffer.span) == 5)
                    } catch {
                        // fixes build failure
                        #expect(throws: Never.self) {
                            throw error
                        }
                    }
                }
                try await server.bind()
                try await server.listen()
                await ready.notify()
                await server.startAsync()
            } catch {
                // fixes build failure
                #expect(throws: Never.self) {
                    throw error
                }
            }
        }

        let client = Task {
            await #expect(throws: Never.self) {
                await ready.wait()
                let client = try await TCP.Socket()
                    .connect(to: "127.0.0.1", port: 5000)
                #expect(try await client.send(fiveBytes.span) == 5)
                var buffer = UniqueArray<UInt8>(
                    repeating: 0,
                    count: fiveBytes.count)
                let received = try await client.receive(into: &buffer)
                #expect(received == fiveBytes.count)
                let isExpected = matches(buffer, fiveBytes)
                #expect(isExpected)
            }
        }

        await client.value
        server.cancel()
        await server.value
    }

    @Test("TCP.Server chained api calls")
    func tcpServerChainedAPICalls() async throws {
        let server = try await TCP.Server(host: "127.0.0.1", port: 5001)
            .onClient { _ in }
            .onError { _ in }
            .bind()

        #expect(server.address == "127.0.0.1:5001")
    }

    @Test("TCP.Server stop terminates the accept loop")
    func tcpServerStop() async throws {
        let server = try TCP.Server(host: "127.0.0.1", port: 5002)
        try await server.bind()
        try await server.listen()

        let loop = Task { await server.startAsync() }
        await server.stop()

        let finished = await completes(within: .seconds(2)) {
            await loop.value
        }
        #expect(finished)
    }
}
