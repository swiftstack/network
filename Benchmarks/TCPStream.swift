import Event
import Network
import Stream

private let streamBufferCapacity = 4096

/// Buffered TCP streams exchanging `UniqueArray` buffers.
///
/// The connection setup and echo protocol match the raw TCP benchmark. Each
/// accepted socket is wrapped in `BufferedStream`, and all reads and writes go
/// through the Stream API; every client keeps one connection busy concurrently.
func benchmarkTCPStream(
    connections: Int = 64,
    messages: Int = 1024,
    byteCount: Int = 1024,
    port: Port = 7000
) async throws {
    let outcome = try await runOnLoop {
        try await runBufferedTCP(
            connections: connections,
            messages: messages,
            byteCount: byteCount,
            port: port)
    }
    report("stream", connections: connections, byteCount: byteCount, outcome: outcome)
}

private func runBufferedTCP(
    connections: Int,
    messages: Int,
    byteCount: Int,
    port: Port
) async throws -> BenchmarkOutcome {
    let listener = try await TCP.Socket()
        .bind(to: "127.0.0.1", port: port)
        .listen()
    defer { try? listener.close() }

    let server = Task {
        await acceptConnections(listener, connections: connections) { socket in
            defer { try? socket.close() }
            await streamEcho(socket, byteCount: byteCount, messages: messages)
        }
    }

    let start = ContinuousClock.now
    let roundTrips = try await withThrowingTaskGroup(of: Int.self) { group in
        for _ in 0..<connections {
            group.addTask {
                try await streamClient(
                    port: port,
                    byteCount: byteCount,
                    messages: messages)
            }
        }

        var total = 0
        for try await count in group {
            total += count
        }
        return total
    }
    let elapsed = ContinuousClock.now - start
    await server.value

    return BenchmarkOutcome(roundTrips: roundTrips, duration: elapsed)
}

private func streamClient(
    port: Port,
    byteCount: Int,
    messages: Int
) async throws -> Int {
    let socket = try await TCP.Socket().connect(to: "127.0.0.1", port: port)
    defer { try? socket.close() }

    let stream = BufferedStream(
        baseStream: TCP.Stream(socket: socket),
        capacity: streamBufferCapacity)
    let payload = makePayload(byteCount)
    var received = UniqueArray<UInt8>(repeating: 0, count: byteCount)

    for _ in 0..<messages {
        try await streamWrite(stream, payload.span)
        try await streamRead(stream, into: &received)
        guard received == payload else {
            throw BenchmarkError.invalidData
        }
    }
    return messages
}

private func streamEcho(
    _ socket: TCP.Socket,
    byteCount: Int,
    messages: Int
) async {
    let stream = BufferedStream(
        baseStream: TCP.Stream(socket: socket),
        capacity: streamBufferCapacity)
    var buffer = UniqueArray<UInt8>(repeating: 0, count: byteCount)

    do {
        for _ in 0..<messages {
            try await streamRead(stream, into: &buffer)
            try await streamWrite(stream, buffer.span)
        }
    } catch {
        // The peer closed or the loop stopped; the client reports the failure.
    }
}

private func streamRead(
    _ stream: borrowing BufferedStream<TCP.Stream>,
    into buffer: inout UniqueArray<UInt8>
) async throws {
    var total = 0
    while total < buffer.count {
        var span = buffer.mutableSpan
        var tail = span._mutatingExtracting(droppingFirst: total)
        let received = try await stream.read(to: &tail)
        guard received > 0 else {
            throw BenchmarkError.unexpectedEOF
        }
        total += received
    }
}

private func streamWrite(
    _ stream: borrowing BufferedStream<TCP.Stream>,
    _ bytes: Span<UInt8>
) async throws {
    var total = 0
    while total < bytes.count {
        let part = bytes.extracting(droppingFirst: total)
        let sent = try await stream.write(from: part)
        guard sent > 0 else {
            throw BenchmarkError.unexpectedEOF
        }
        total += sent
    }
    try await stream.flush()
}
