import Event
import Stream
import Network

@MainActor
func benchmarkTCPStream(
    byteCount size: Int = 1024,
    duration: Duration = .seconds(1)
) async throws {
    var iterations = 0
    let data = [UInt8](repeating: 42, count: size)

    Task {
        do {
            let listener = try await TCP.Socket()
                .bind(to: "127.0.0.1", port: 7000)
                .listen()

            let server = try await listener.accept()
            let stream = BufferedStream(
                baseStream: TCP.Stream(socket: server),
                capacity: size
            )

            let storage = UnsafeMutableBufferPointer<UInt8>.allocate(
                capacity: size)
            defer { storage.deallocate() }
            var span = MutableSpan(_unsafeElements: storage)

            while await loop.state == .running {
                var r = 0
                var w = 0

                while r != size {
                    r += try await stream.read(to: &span)
                }
                while w != size {
                    w += try await stream.write(from: data.span)
                }

                guard r == w && w == size else {
                    fatalError("invalid data")
                }
            }
        } catch {
            print("server error: \(error)")
        }
    }

    Task {
        do {
            let client = try await TCP.Socket().connect(
                to: "127.0.0.1",
                port: 7000
            )
            let stream = BufferedStream(
                baseStream: TCP.Stream(socket: client),
                capacity: size
            )

            let storage = UnsafeMutableBufferPointer<UInt8>.allocate(
                capacity: size)
            defer { storage.deallocate() }
            var span = MutableSpan(_unsafeElements: storage)

            while await loop.state == .running {
                var r = 0
                var w = 0

                while w != size {
                    w += try await stream.write(from: data.span)
                }
                while r != size {
                    r += try await stream.read(to: &span)
                }

                guard r == w && w == size else {
                    fatalError("invalid data")
                }
                iterations += 1
            }
        } catch {
            print("server error: \(error)")
        }
    }

    Task {
        do {
            try await Task.sleep(for: duration)
            await loop.terminate()
        } catch {
            print("loop.terminate error: \(error)")
        }
    }

    await loop.run(pollerTimeout: .milliseconds(0))
    print("stream: ", Double(iterations) / Double(duration.components.seconds))
}
