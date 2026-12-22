import IPC
import Testing
import Event
import Platform

@testable import Network

extension NetworkTests {

    @Test("TCP.Socket uses Span buffers")
    func tcpSocketSpanBuffers() async throws {
        let ready = Condition()
        let port: Port = 8100

        let server = Task {
            do {
                let listener = try await TCP.Socket()
                    .bind(to: "127.0.0.1", port: port)
                    .listen()
                defer { try? listener.close() }
                await ready.notify()

                let client = try await listener.accept()
                defer { try? client.close() }

                var buffer = UniqueArray<UInt8>(repeating: 0, count: 64)
                let received = try await client.receive(into: &buffer)
                #expect(received == buffer.count)

                let sent = try await client.send(buffer.span)
                #expect(sent == buffer.count)
            } catch {
                Issue.record("\(error)")
                await ready.notify()
            }
        }

        let client = Task {
            await ready.wait()
            do {
                let payload = UniqueArray<UInt8>(repeating: 0x2A, count: 64)
                let socket = try await TCP.Socket()
                    .connect(to: "127.0.0.1", port: port)
                defer { try? socket.close() }

                let sent = try await socket.send(payload.span)
                #expect(sent == payload.count)

                var buffer = UniqueArray<UInt8>(
                    repeating: 0,
                    count: payload.count)
                let received = try await socket.receive(into: &buffer)
                #expect(received == payload.count)

                let matches = buffer == payload
                #expect(matches)
            } catch {
                Issue.record("\(error)")
            }
        }

        await server.value
        await client.value
    }
}
