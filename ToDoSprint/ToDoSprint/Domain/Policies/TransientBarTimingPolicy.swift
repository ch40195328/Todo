import Foundation

/// How long a bar lives (BT 3.2 "Undo toasts", APP-FLOW O-1, O-2; SP AC-53). Pure. TSD BT 6.10.
enum TransientBarTimingPolicy {
    static let standardDuration: Duration = .seconds(6)

    /// undo without AT: 6 s, does not end on a data change (AC-32). undo with AT: no timeout, ends on
    /// a data change (AC-43, AC-47). sprintOffer and extendConfirmation (O-6): 6 s without AT, none with AT;
    /// always end on a data change (BT TSD 6.10 table).
    static func window(for tag: TransientBarKindTag, assistiveTechnologyRunning: Bool) -> TransientBarWindow {
        let timeout: Duration? = assistiveTechnologyRunning ? nil : standardDuration
        switch tag {
        case .undo:
            return TransientBarWindow(timeout: timeout, endsOnDataChange: assistiveTechnologyRunning)
        case .sprintOffer, .extendConfirmation:
            return TransientBarWindow(timeout: timeout, endsOnDataChange: true)
        }
    }
}
