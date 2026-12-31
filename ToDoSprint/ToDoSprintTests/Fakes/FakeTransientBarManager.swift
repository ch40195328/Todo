import Foundation
import Synchronization
@testable import ToDoSprint

/// Iteration 2 stub compile fix: a `TransientBarManager` that holds bars in memory with no timers.
/// `barUpdates()` emits the current bars, then after every change.
final class FakeTransientBarManager: TransientBarManager {
    private struct State {
        var bars: [TransientBar] = []
        var windows: [TransientBarID: TransientBarWindow] = [:]
        var continuations: [UUID: AsyncStream<[TransientBar]>.Continuation] = [:]
        var assistiveTechnologyRunning = false
    }

    private let state = Mutex(State())

    init() {}

    var storedBars: [TransientBar] { state.withLock { $0.bars } }

    func setAssistiveTechnologyRunning(_ running: Bool) {
        state.withLock { $0.assistiveTechnologyRunning = running }
    }

    func show(_ bar: TransientBar, window: TransientBarWindow) async {
        change { state in
            state.bars.append(bar)
            state.windows[bar.id] = window
        }
    }

    func bar(_ id: TransientBarID) async -> TransientBar? {
        state.withLock { state in state.bars.first { $0.id == id } }
    }

    func bars() async -> [TransientBar] {
        storedBars
    }

    func dismiss(_ ids: [TransientBarID]) async {
        change { state in state.bars.removeAll { ids.contains($0.id) } }
    }

    func endBarsThatEndOnDataChange() async {
        change { state in
            let windows = state.windows
            state.bars.removeAll { windows[$0.id]?.endsOnDataChange ?? false }
        }
    }

    func barUpdates() -> AsyncStream<[TransientBar]> {
        let (stream, continuation) = AsyncStream<[TransientBar]>.makeStream()
        let id = UUID()
        let current = state.withLock { state -> [TransientBar] in
            state.continuations[id] = continuation
            return state.bars
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { state in state.continuations[id] = nil }
        }
        continuation.yield(current)
        return stream
    }

    func isAssistiveTechnologyRunning() async -> Bool {
        state.withLock { $0.assistiveTechnologyRunning }
    }

    private func change(_ body: (inout State) -> Void) {
        let (bars, continuations) = state.withLock { state in
            body(&state)
            return (state.bars, Array(state.continuations.values))
        }
        for continuation in continuations { continuation.yield(bars) }
    }
}
