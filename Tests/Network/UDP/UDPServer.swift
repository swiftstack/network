import IPC
import Testing
import Event
import Platform

@testable import Network

@Test("UDP.Server")
func udpServer() async throws {
    let ready = Condition()

    let fiveBytes: [UInt8] = [0, 1, 2, 3, 4]

    Task {
        do {
            let server = try UDP.Server(host: "127.0.0.1", port: 8000)
            await server.onData { (bytes, from) in
                await #expect(throws: Never.self) {
                    #expect(bytes == fiveBytes)
                    let socket = try UDP.Socket()
                    let sent = try await socket.send(bytes: bytes, to: from)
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

    Task {
        await #expect(throws: Never.self) {
            let server = try Socket.Address("127.0.0.1", port: 8000)
            let socket = try UDP.Socket()

            await ready.wait()

            let sent = try await socket.send(bytes: fiveBytes, to: server)
            #expect(sent == 5)

            let (data, _) = try await socket.receive(maxLength: 5)
            #expect(data == fiveBytes)
        }
        await loop.terminate()
    }

    await loop.run()
}

@Test("UDP.Server chained api calls")
func udpServerChainedAPICalls() async throws {
    let address = try await UDP.Server(host: "127.0.0.1", port: 8001)
        .onData { _, _ in }
        .onError { _ in }
        .address

    #expect(address == "127.0.0.1:8001")
}
