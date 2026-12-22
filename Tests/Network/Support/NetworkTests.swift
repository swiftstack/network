import Testing
import _Concurrency

@Suite(.serialized)
struct NetworkTests {}

/// Runs `body` and reports whether it finished within `duration`.
func completes(
    within duration: Duration,
    _ body: @escaping @Sendable () async -> Void
) async -> Bool {
    await withTaskGroup(of: Bool.self) { group in
        group.addTask {
            await body()
            return true
        }
        group.addTask {
            try? await Task.sleep(for: duration)
            return false
        }
        let result = await group.next() ?? false
        group.cancelAll()
        return result
    }
}
