import Foundation

/// O-1 and O-2 copy (APP-FLOW O-1, O-2; BT TSD 8.5). Pure.
extension TransientBarsViewModel {
    var undoTitle: String { "Undo" }
    /// Posted with each new toast (high priority).
    var undoAvailableAnnouncement: String { "Undo available" }
    var offerButtonTitle: String { "Add to this sprint" }

    /// "2 more".
    func collapsedText(count: Int) -> String {
        fatalError("Iteration 2 stub")
    }
}
