import IPC
import Testing
import Event
import Platform

@testable import Stream
@testable import Network

extension NetworkTests {

    @Test("NetworkStream")
    func networkStream() async throws {
        let fiveBytes: [UInt8] = [0, 1, 2, 3, 4]
        let ready = Condition()

        let server = Task {
            let listener = try await TCP.Socket()
                .bind(to: "127.0.0.1", port: 7000)
                .listen()
            await ready.notify()

            let server = try await listener.accept()
            let stream = TCP.Stream(socket: server)

            var buffer = UniqueArray<UInt8>(
                repeating: 0,
                count: fiveBytes.count)
            var span = buffer.mutableSpan
            #expect(try await stream.read(to: &span) == 5)
            let isExpected = matches(buffer, fiveBytes)
            #expect(isExpected)

            #expect(try await stream.write(fiveBytes.span) == 5)
        }

        let client = Task {
            await ready.wait()
            do {
                let client = try await TCP.Socket()
                    .connect(to: "127.0.0.1", port: 7000)
                let stream = TCP.Stream(socket: client)
                #expect(try await stream.write(fiveBytes.span) == 5)

                var buffer = UniqueArray<UInt8>(
                    repeating: 0,
                    count: fiveBytes.count)
                var span = buffer.mutableSpan
                #expect(try await stream.read(to: &span) == 5)
                let isExpected = matches(buffer, fiveBytes)
                #expect(isExpected)
            } catch {
                Issue.record("\(error)")
            }
        }

        try await server.value
        await client.value
    }

    @Test("NetworkStreamError")
    func networkStreamError() async throws {
        let ready = Condition()

        let accepted = Condition()

        let server = Task {
            let listener = try await TCP.Socket()
                .bind(to: "127.0.0.1", port: 7001)
                .listen()
            await ready.notify()

            _ = try await listener.accept()
            await accepted.notify()
        }

        let client = Task {
            await ready.wait()
            let client = try await TCP.Socket()
                .connect(to: "127.0.0.1", port: 7001)
            let stream = TCP.Stream(socket: client)
            // Close only after the server accepted: otherwise accept can reuse
            // the closed descriptor and the stream stops failing with EBADF.
            await accepted.wait()
            try client.close()

            var buffer = UniqueArray<UInt8>(repeating: 0, count: 100)
            var span = buffer.mutableSpan
            await #expect(throws: Socket.Error.badDescriptor) {
                _ = try await stream.read(to: &span)
            }
            await #expect(throws: Socket.Error.badDescriptor) {
                _ = try await stream.write(buffer.span)
            }

        }

        try await server.value
        try await client.value
    }
}
