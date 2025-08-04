import Testing
import Event
import Platform

@testable import Stream
@testable import Network

@Test("TCP.Client")
func tcpClient() async throws {
    let fiveBytes: [UInt8] = [0, 1, 2, 3, 4]

    Task {
        let socket = try await TCP.Socket()
            .bind(to: "127.0.0.1", port: 6000)
            .listen()

        let client = try await socket.accept()
        let bytes = try await client.receive(maxLength: 5)
        _ = try await client.send(bytes: bytes)
    }

    Task {
        let stream = try await TCP.Client(host: "127.0.0.1", port: 6000)
            .connect()
        #expect(try await stream.write(from: fiveBytes, byteCount: 5) == 5)

        var buffer = [UInt8](repeating: 0, count: 5)
        #expect(try await stream.read(to: &buffer, byteCount: 5) == 5)
        #expect(buffer == fiveBytes)

        await loop.terminate()
    }

    await loop.run()
}
