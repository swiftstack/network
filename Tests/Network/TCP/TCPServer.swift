import IPC
import Testing
import Event
import Platform

@testable import Network

@Test("TCP.Server")
func tcpServer() async throws {
    let ready = Condition()

    let fiveBytes: [UInt8] = [0, 1, 2, 3, 4]

    Task {
        do {
            let server = try TCP.Server(host: "127.0.0.1", port: 5000)
            await server.onClient { socket in
                do {
                    #expect(try await socket.receive(maxLength: 5) == fiveBytes)
                    #expect(try await socket.send(bytes: fiveBytes) == 5)
                } catch {
                    // fixes build failure
                    #expect(throws: Never.self) {
                        throw error
                    }
                }
            }
            await ready.notify()
            try await server.start()
        } catch {
            // fixes build failure
            #expect(throws: Never.self) {
                throw error
            }
        }
    }

    Task {
        await #expect(throws: Never.self) {
            await ready.wait()
            let client = try await TCP.Socket()
                .connect(to: "127.0.0.1", port: 5000)
            #expect(try await client.send(bytes: fiveBytes) == 5)
            #expect(try await client.receive(maxLength: 5) == fiveBytes)
        }

        await loop.terminate()
    }

    await loop.run()
}

@Test("TCP.Server chained api calls")
func tcpServerChainedAPICalls() async throws {
    let server = try await TCP.Server(host: "127.0.0.1", port: 5001)
        .onClient { _ in }
        .onError { _ in }
        .bind()

    #expect(server.address == "127.0.0.1:5001")
}
