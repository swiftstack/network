import IPC
import Testing
import Event
import Platform

@testable import Stream
@testable import Network

@Test("NetworkStream")
func networkStream() async throws {
    let fiveBytes: [UInt8] = [0, 1, 2, 3, 4]
    let ready = Condition()

    Task {
        let listener = try await TCP.Socket()
            .bind(to: "127.0.0.1", port: 7000)
            .listen()
        await ready.notify()

        let server = try await listener.accept()
        let stream = TCP.Stream(socket: server)

        let storage = UnsafeMutableBufferPointer<UInt8>.allocate(capacity: 5)
        defer { storage.deallocate() }
        var span = MutableSpan(_unsafeElements: storage)
        #expect(try await stream.read(to: &span) == 5)
        #expect(Array(storage) == fiveBytes)

        #expect(try await stream.write(from: fiveBytes.span) == 5)
    }

    Task {
        await ready.wait()
        do {
            let client = try await TCP.Socket()
                .connect(to: "127.0.0.1", port: 7000)
            let stream = TCP.Stream(socket: client)
            #expect(try await stream.write(from: fiveBytes.span) == 5)

            let storage = UnsafeMutableBufferPointer<UInt8>.allocate(
                capacity: 5)
            defer { storage.deallocate() }
            var span = MutableSpan(_unsafeElements: storage)
            #expect(try await stream.read(to: &span) == 5)
        } catch {
            Issue.record("\(error)")
        }
        await loop.terminate()
    }

    await loop.run()
}

@Test("NetworkStreamError")
func networkStreamError() async throws {
    let ready = Condition()

    let accepted = Condition()

    Task {
        let listener = try await TCP.Socket()
            .bind(to: "127.0.0.1", port: 7001)
            .listen()
        await ready.notify()

        _ = try await listener.accept()
        await accepted.notify()
    }

    Task {
        await ready.wait()
        let client = try await TCP.Socket().connect(to: "127.0.0.1", port: 7001)
        let stream = TCP.Stream(socket: client)
        // Close only after the server accepted: otherwise accept can reuse
        // the closed descriptor and the stream stops failing with EBADF.
        await accepted.wait()
        try client.close()

        let storage = UnsafeMutableBufferPointer<UInt8>.allocate(capacity: 100)
        defer { storage.deallocate() }
        var span = MutableSpan(_unsafeElements: storage)
        await #expect(throws: Socket.Error.badDescriptor) {
            _ = try await stream.read(to: &span)
        }
        await #expect(throws: Socket.Error.badDescriptor) {
            _ = try await stream.write(from: Span(_unsafeElements: storage))
        }

        await loop.terminate()
    }

    await loop.run()
}
