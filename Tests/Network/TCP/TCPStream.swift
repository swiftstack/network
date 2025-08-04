import Testing
import Event
import Platform

@testable import Stream
@testable import Network

@Test("NetworkStream")
func networkStream() async throws {
    let fiveBytes: [UInt8] = [0, 1, 2, 3, 4]

    Task {
        let listener = try await TCP.Socket()
            .bind(to: "127.0.0.1", port: 7000)
            .listen()

        let server = try await listener.accept()
        let stream = TCP.Stream(socket: server)

        var buffer = [UInt8](repeating: 0, count: 5)
        #expect(try await stream.read(to: &buffer, byteCount: 5) == 5)
        #expect(buffer == fiveBytes)

        #expect(try await stream.write(from: fiveBytes, byteCount: 5) == 5)
    }

    Task {
        let client = try await TCP.Socket().connect(to: "127.0.0.1", port: 7000)
        let stream = TCP.Stream(socket: client)
        #expect(try await stream.write(from: fiveBytes, byteCount: 5) == 5)

        var buffer = [UInt8](repeating: 0, count: 5)
        #expect(try await stream.read(to: &buffer, byteCount: 5) == 5)

        await loop.terminate()
    }

    await loop.run()
}

@Test("NetworkStreamError")
func networkStreamError() async throws {
    Task {
        let listener = try await TCP.Socket()
            .bind(to: "127.0.0.1", port: 7001)
            .listen()

        _ = try await listener.accept()
    }

    Task {
        let client = try await TCP.Socket().connect(to: "127.0.0.1", port: 7001)
        let stream = TCP.Stream(socket: client)
        try client.close()

        var buffer = [UInt8](repeating: 0, count: 100)
        await #expect(throws: Socket.Error.badDescriptor) {
            _ = try await stream.read(to: &buffer, byteCount: 5)
        }
        await #expect(throws: Socket.Error.badDescriptor) {
            _ = try await stream.write(from: buffer, byteCount: buffer.count)
        }

        await loop.terminate()
    }

    await loop.run()
}
