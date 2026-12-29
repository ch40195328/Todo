import Foundation

/// "Can't open your tasks" (SP AC-66, SP UX 7): no message, one button "Try Again", no Cancel or OK.
struct LaunchAlertDisplay: Hashable, Sendable {
    let title: String
    let retryTitle: String

    static let cannotOpen = LaunchAlertDisplay(title: "Can't open your tasks", retryTitle: "Try Again")
}
