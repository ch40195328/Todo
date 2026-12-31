import Foundation

/// In-memory state of the app-level overlay: undo toasts (O-1) and the "Add to this sprint?" bar (O-2).
/// Bars are not persisted. Which bars to end is decided in CoreInteractor (BT TSD 5.5, 6.11). TSD BT 4.2.
protocol TransientBarManager: Sendable {
    func show(_ bar: TransientBar, window: TransientBarWindow) async
    /// Peek; nil when gone.
    func bar(_ id: TransientBarID) async -> TransientBar?
    /// All live bars, oldest first.
    func bars() async -> [TransientBar]
    /// Unknown ids are ignored.
    func dismiss(_ ids: [TransientBarID]) async
    func endBarsThatEndOnDataChange() async
    /// The current bars, then on every change; oldest first.
    func barUpdates() -> AsyncStream<[TransientBar]>
    /// Via `AccessibilityService`.
    func isAssistiveTechnologyRunning() async -> Bool
}

/// Starts one `ClockService.sleep` per bar with a timeout and removes the bar when it fires. No other logic.
/// Every change of the bars happens inside one synchronous actor method, so nothing is awaited between
/// reading the bars and changing them.
actor DefaultTransientBarManager: TransientBarManager {
    private struct LiveBar {
        let bar: TransientBar
        let window: TransientBarWindow
        let timer: _Concurrency.Task<Void, Never>?
    }

    private let clock: any ClockService
    private let accessibility: any AccessibilityService
    /// Oldest first.
    private var live: [LiveBar] = []
    private var subscribers = StreamSubscribers<[TransientBar]>()

    init(clock: any ClockService, accessibility: any AccessibilityService) {
        self.clock = clock
        self.accessibility = accessibility
    }

    /// A bar with an id already shown replaces it (and its timer).
    func show(_ bar: TransientBar, window: TransientBarWindow) {
        live.filter { $0.bar.id == bar.id }.forEach { $0.timer?.cancel() }
        live.removeAll { $0.bar.id == bar.id }
        let timer = window.timeout.map { startTimer(for: bar.id, after: $0) }
        live.append(LiveBar(bar: bar, window: window, timer: timer))
        publish()
    }

    func bar(_ id: TransientBarID) -> TransientBar? {
        live.first { $0.bar.id == id }?.bar
    }

    func bars() -> [TransientBar] {
        live.map(\.bar)
    }

    func dismiss(_ ids: [TransientBarID]) {
        remove { ids.contains($0.bar.id) }
    }

    func endBarsThatEndOnDataChange() {
        remove { $0.window.endsOnDataChange }
    }

    nonisolated func barUpdates() -> AsyncStream<[TransientBar]> {
        let (stream, continuation) = AsyncStream<[TransientBar]>.makeStream()
        let id = UUID()
        let registration = _Concurrency.Task { await self.register(id, continuation) }
        continuation.onTermination = { _ in
            registration.cancel()
            _Concurrency.Task { await self.unregister(id) }
        }
        return stream
    }

    func isAssistiveTechnologyRunning() async -> Bool {
        await accessibility.isAssistiveTechnologyRunning()
    }

    // MARK: - Private

    private func startTimer(for id: TransientBarID, after timeout: Duration) -> _Concurrency.Task<Void, Never> {
        let clock = self.clock
        return _Concurrency.Task { [weak self] in
            do {
                try await clock.sleep(for: timeout)
            } catch {
                return
            }
            await self?.timerFired(id)
        }
    }

    private func timerFired(_ id: TransientBarID) {
        remove { $0.bar.id == id }
    }

    private func remove(where shouldRemove: (LiveBar) -> Bool) {
        let removed = live.filter(shouldRemove)
        guard !removed.isEmpty else { return }
        live.removeAll(where: shouldRemove)
        removed.forEach { $0.timer?.cancel() }
        publish()
    }

    private func publish() {
        subscribers.send(live.map(\.bar))
    }

    private func register(_ id: UUID, _ continuation: AsyncStream<[TransientBar]>.Continuation) {
        guard !_Concurrency.Task.isCancelled else { return }
        subscribers.add(id, continuation, current: live.map(\.bar))
    }

    private func unregister(_ id: UUID) {
        subscribers.remove(id)
    }
}
