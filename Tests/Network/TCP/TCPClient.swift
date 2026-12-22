import IPC
import Testing
import Event
import Platform

@testable import Stream
@testable import Network

extension NetworkTests {

    @Test("TCP.Client")
    func tcpClient() async throws {
        let fiveBytes: [UInt8] = [0, 1, 2, 3, 4]
        let ready = Condition()

        let server = Task {
            let socket = try await TCP.Socket()
                .bind(to: "127.0.0.1", port: 6000)
                .listen()
            await ready.notify()

            let client = try await socket.accept()
            var buffer = UniqueArray<UInt8>(
                repeating: 0,
                count: fiveBytes.count)
            let received = try await client.receive(into: &buffer)
            #expect(received == fiveBytes.count)
            _ = try await client.send(buffer.span)
        }

        let client = Task {
            await ready.wait()
            do {
                let stream = try await TCP.Client(host: "127.0.0.1", port: 6000)
                    .connect()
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
}
