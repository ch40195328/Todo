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
actor DefaultTransientBarManager: TransientBarManager {
    private let clock: any ClockService
    private let accessibility: any AccessibilityService

    init(clock: any ClockService, accessibility: any AccessibilityService) {
        self.clock = clock
        self.accessibility = accessibility
    }

    func show(_ bar: TransientBar, window: TransientBarWindow) async {
        fatalError("Iteration 2 stub")
    }

    func bar(_ id: TransientBarID) async -> TransientBar? {
        fatalError("Iteration 2 stub")
    }

    func bars() async -> [TransientBar] {
        fatalError("Iteration 2 stub")
    }

    func dismiss(_ ids: [TransientBarID]) async {
        fatalError("Iteration 2 stub")
    }

    func endBarsThatEndOnDataChange() async {
        fatalError("Iteration 2 stub")
    }

    nonisolated func barUpdates() -> AsyncStream<[TransientBar]> {
        fatalError("Iteration 2 stub")
    }

    func isAssistiveTechnologyRunning() async -> Bool {
        fatalError("Iteration 2 stub")
    }
}
