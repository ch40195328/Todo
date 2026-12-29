import Foundation

/// Polls `condition` on the main actor until it holds or `timeout` passes. Never uses the app clock.
@MainActor
func waitUntil(timeout: Duration = .seconds(2), _ condition: () -> Bool) async -> Bool {
    let clock = ContinuousClock()
    let deadline = clock.now.advanced(by: timeout)
    while !condition() {
        if clock.now >= deadline { return false }
        try? await _Concurrency.Task.sleep(for: .milliseconds(5))
    }
    return true
}

/// Subscribes to a stream on the main actor and records every value it emits.
@MainActor
final class StreamRecorder<Element: Sendable> {
    private(set) var values: [Element] = []
    private var task: _Concurrency.Task<Void, Never>?

    init(_ stream: AsyncStream<Element>) {
        task = _Concurrency.Task { [weak self] in
            for await value in stream {
                self?.values.append(value)
            }
        }
    }

    /// Waits until at least `count` values arrived (or the timeout passes) and returns what was recorded.
    func waitForValues(_ count: Int, timeout: Duration = .seconds(2)) async -> [Element] {
        _ = await waitUntil(timeout: timeout) { self.values.count >= count }
        return values
    }

    func cancel() {
        task?.cancel()
        task = nil
    }
}
