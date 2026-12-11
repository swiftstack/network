import IPC
import Testing
import Event
import Platform

@testable import Stream
@testable import Network

@Test("TCP.Client")
func tcpClient() async throws {
    let fiveBytes: [UInt8] = [0, 1, 2, 3, 4]
    let ready = Condition()

    Task {
        let socket = try await TCP.Socket()
            .bind(to: "127.0.0.1", port: 6000)
            .listen()
        await ready.notify()

        let client = try await socket.accept()
        let bytes = try await client.receive(maxLength: 5)
        _ = try await client.send(bytes: bytes)
    }

    Task {
        await ready.wait()
        do {
            let stream = try await TCP.Client(host: "127.0.0.1", port: 6000)
                .connect()
            #expect(try await stream.write(from: fiveBytes.span) == 5)

            let storage = UnsafeMutableBufferPointer<UInt8>.allocate(
                capacity: 5)
            defer { storage.deallocate() }
            var span = MutableSpan(_unsafeElements: storage)
            #expect(try await stream.read(to: &span) == 5)
            #expect(Array(storage) == fiveBytes)
        } catch {
            Issue.record("\(error)")
        }
        await loop.terminate()
    }

    await loop.run()
}
