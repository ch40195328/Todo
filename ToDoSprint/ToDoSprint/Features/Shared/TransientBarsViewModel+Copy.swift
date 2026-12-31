import Foundation

/// O-1 and O-2 copy (APP-FLOW O-1, O-2, O-5; BT TSD 8.5). Pure.
extension TransientBarsViewModel {
    var undoTitle: String { "Undo" }
    /// Posted with each new toast (high priority).
    var undoAvailableAnnouncement: String { "Undo available" }
    var offerButtonTitle: String { "Add to this sprint" }

    /// O-5 action variant.
    var alertTitle: String { "Couldn't save" }
    var alertMessage: String { "Nothing was changed. Try again." }
    var alertRetryTitle: String { "Try Again" }
    var alertDismissTitle: String { "OK" }

    /// "2 more".
    func collapsedText(count: Int) -> String {
        "\(count) more"
    }

    /// "Undo, Deleted “Call bank”": the Undo button names its toast for VoiceOver.
    func undoAccessibilityLabel(for toast: UndoToastDisplay) -> String {
        "\(undoTitle), \(toast.message)"
    }
}
