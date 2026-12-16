import Event
import Network

enum BenchmarkError: Error {
    case unexpectedEOF
    case invalidData
}

struct BenchmarkOutcome: Sendable {
    let roundTrips: Int
    let duration: Duration
}

func runOnLoop<T: Sendable>(
    _ body: @escaping @Sendable () async throws -> T
) async throws -> T {
    let task = Task {
        do {
            let value = try await body()
            await loop.terminate()
            return value
        } catch {
            await loop.terminate()
            throw error
        }
    }
    await loop.run(pollerTimeout: .zero)
    return try await task.value
}

func acceptConnections(
    _ listener: TCP.Socket,
    connections: Int,
    handler: @escaping @Sendable (TCP.Socket) async -> Void
) async {
    await withTaskGroup(of: Void.self) { group in
        for _ in 0..<connections {
            do {
                let socket = try await listener.accept()
                group.addTask { await handler(socket) }
            } catch {
                break
            }
        }
    }
}

func makePayload(_ byteCount: Int) -> UniqueArray<UInt8> {
    var payload = UniqueArray<UInt8>(capacity: byteCount)
    payload.edit { output in
        for index in 0..<byteCount {
            output.append(UInt8(truncatingIfNeeded: index))
        }
    }
    return payload
}

func seconds(_ duration: Duration) -> Double {
    Double(duration.components.seconds)
        + Double(duration.components.attoseconds) / 1e18
}

func report(
    _ name: String,
    connections: Int,
    byteCount: Int,
    outcome: BenchmarkOutcome
) {
    let elapsed = seconds(outcome.duration)
    let roundTripsPerSecond = Double(outcome.roundTrips) / elapsed
    let megabytesPerSecond = Double(outcome.roundTrips * byteCount * 2)
        / elapsed / 1_048_576
    print(
        "\(name): \(connections) conns, \(outcome.roundTrips) round trips,"
            + " \(byteCount) B — \(Int(roundTripsPerSecond)) rt/s,"
            + " \(Int(megabytesPerSecond)) MB/s")
}
