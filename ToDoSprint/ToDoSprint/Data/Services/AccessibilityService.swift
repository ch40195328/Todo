import Foundation
import UIKit

/// Thin wrapper over the assistive technology state (VoiceOver or Switch Control). No logic. TSD BT 4.1.
protocol AccessibilityService: Sendable {
    @MainActor func isAssistiveTechnologyRunning() -> Bool
    /// The current value, then on every change.
    func assistiveTechnologyChanges() -> AsyncStream<Bool>
}

/// Wraps `UIAccessibility.isVoiceOverRunning`, `isSwitchControlRunning` and their change notifications.
final class SystemAccessibilityService: AccessibilityService {
    private static let statusNotifications: [Notification.Name] = [
        UIAccessibility.voiceOverStatusDidChangeNotification,
        UIAccessibility.switchControlStatusDidChangeNotification,
    ]

    init() {}

    @MainActor func isAssistiveTechnologyRunning() -> Bool {
        Self.readStatus()
    }

    /// One continuation per call, finished and removed on termination.
    func assistiveTechnologyChanges() -> AsyncStream<Bool> {
        let (stream, continuation) = AsyncStream<Bool>.makeStream()
        let listener = _Concurrency.Task {
            continuation.yield(await Self.readStatus())
            await withTaskGroup(of: Void.self) { group in
                for name in Self.statusNotifications {
                    group.addTask {
                        for await _ in NotificationCenter.default.notifications(named: name) {
                            continuation.yield(await Self.readStatus())
                        }
                    }
                }
            }
            continuation.finish()
        }
        continuation.onTermination = { _ in listener.cancel() }
        return stream
    }

    @MainActor private static func readStatus() -> Bool {
        UIAccessibility.isVoiceOverRunning || UIAccessibility.isSwitchControlRunning
    }
}
