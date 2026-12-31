import Foundation

/// Thin wrapper over the assistive technology state (VoiceOver or Switch Control). No logic. TSD BT 4.1.
protocol AccessibilityService: Sendable {
    @MainActor func isAssistiveTechnologyRunning() -> Bool
    /// The current value, then on every change.
    func assistiveTechnologyChanges() -> AsyncStream<Bool>
}

/// Wraps `UIAccessibility.isVoiceOverRunning`, `isSwitchControlRunning` and their change notifications.
final class SystemAccessibilityService: AccessibilityService {
    init() {}

    @MainActor func isAssistiveTechnologyRunning() -> Bool {
        fatalError("Iteration 2 stub")
    }

    func assistiveTechnologyChanges() -> AsyncStream<Bool> {
        fatalError("Iteration 2 stub")
    }
}
