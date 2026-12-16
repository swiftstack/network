import Event
import Network

/// Raw TCP connections exchanging `UniqueArray` buffers.
///
/// Every client opens a connection and sends the same message back and forth
/// with the echo server for the requested number of round trips. All clients
/// run concurrently, so the benchmark measures `connections` simultaneous
/// connections rather than a chain of one-shot requests.
func benchmarkTCPServer(
    connections: Int = 64,
    messages: Int = 1024,
    byteCount: Int = 1024,
    port: Port = 4444
) async throws {
    let outcome = try await runOnLoop {
        try await runRawTCP(
            connections: connections,
            messages: messages,
            byteCount: byteCount,
            port: port)
    }
    report("raw", connections: connections, byteCount: byteCount, outcome: outcome)
}

private func runRawTCP(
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
            await rawEcho(socket, byteCount: byteCount, messages: messages)
        }
    }

    let start = ContinuousClock.now
    let roundTrips = try await withThrowingTaskGroup(of: Int.self) { group in
        for _ in 0..<connections {
            group.addTask {
                try await rawClient(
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

private func rawClient(
    port: Port,
    byteCount: Int,
    messages: Int
) async throws -> Int {
    let socket = try await TCP.Socket().connect(to: "127.0.0.1", port: port)
    defer { try? socket.close() }

    let payload = makePayload(byteCount)
    var received = UniqueArray<UInt8>(repeating: 0, count: byteCount)

    for _ in 0..<messages {
        try await rawWrite(socket, payload.span)
        try await rawRead(socket, into: &received)
        guard received == payload else {
            throw BenchmarkError.invalidData
        }
    }
    return messages
}

private func rawEcho(
    _ socket: TCP.Socket,
    byteCount: Int,
    messages: Int
) async {
    var buffer = UniqueArray<UInt8>(repeating: 0, count: byteCount)
    do {
        for _ in 0..<messages {
            try await rawRead(socket, into: &buffer)
            try await rawWrite(socket, buffer.span)
        }
    } catch {
        // The peer closed or the loop stopped; the client reports the failure.
    }
}

private func rawRead(
    _ socket: TCP.Socket,
    into buffer: inout UniqueArray<UInt8>
) async throws {
    var total = 0
    while total < buffer.count {
        var span = buffer.mutableSpan
        var tail = span._mutatingExtracting(droppingFirst: total)
        let (pointer, count) = tail.withUnsafeMutableBufferPointer { buffer in
            (
                buffer.baseAddress.map { UnsafeMutableRawPointer($0) },
                buffer.count
            )
        }
        guard let pointer, count > 0 else {
            throw BenchmarkError.unexpectedEOF
        }
        let received = try await socket.receive(to: pointer, count: count)
        guard received > 0 else {
            throw BenchmarkError.unexpectedEOF
        }
        total += received
    }
}

private func rawWrite(
    _ socket: TCP.Socket,
    _ bytes: Span<UInt8>
) async throws {
    var total = 0
    while total < bytes.count {
        let part = bytes.extracting(droppingFirst: total)
        let (pointer, count) = part.withUnsafeBufferPointer { buffer in
            (
                buffer.baseAddress.map { UnsafeRawPointer($0) },
                buffer.count
            )
        }
        guard let pointer, count > 0 else {
            throw BenchmarkError.unexpectedEOF
        }
        let sent = try await socket.send(bytes: pointer, count: count)
        guard sent > 0 else {
            throw BenchmarkError.unexpectedEOF
        }
        total += sent
    }
}
