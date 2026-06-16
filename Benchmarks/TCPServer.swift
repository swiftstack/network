import Event
import Network

func benchmarkTCPServer(
    clients: Int = 10,
    duration: Duration = .seconds(1)
) async throws {
    let server = try TCP.Server(host: "0.0.0.0", port: 4444)

    await server.onError { error in
        print("error: \(error)")
    }

    await server.onClient { client in
        Task {
            do {
                var buffer = [UInt8](repeating: 0, count: 4096)
                while true {
                    let received = try await client.receive(
                        to: &buffer,
                        count: buffer.count
                    )
                    let sent = try await client.send(
                        bytes: [UInt8](buffer[..<received])
                    )
                    guard received == sent else {
                        print("error: failed to send all data")
                        break
                    }
                }
            } catch {
                print("server.onClient error: \(error)")
            }
        }
    }

    Task {
        do {
            try await server.start()
        } catch {
            print("server error: \(error)")
        }
    }

    Task {
        await loop.run()
    }

    let iterations = try await withThrowingTaskGroup(of: Int.self) { group in
        for i in 0..<clients {
            group.addTask {
                let message = [UInt8]("client \(i) says hello".utf8)
                var buffer = [UInt8](repeating: 0, count: message.count)
                let client = try await TCP.Client(
                    host: "127.0.0.1",
                    port: 4444
                )
                .connect()

                var iterations = 0

                while !Task.isCancelled {
                    let sent = try await client.write(
                        from: message,
                        byteCount: message.count
                    )
                    precondition(sent == message.count)

                    let read = try await client.read(
                        to: &buffer,
                        byteCount: buffer.count
                    )
                    precondition(read == sent)

                    iterations += 1
                }

                return iterations
            }
        }

        try await Task.sleep(for: duration)
        group.cancelAll()

        return try await group.reduce(0, +)
    }

    print("server: ", Double(iterations) / Double(duration.components.seconds))
}
