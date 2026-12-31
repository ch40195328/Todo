import Foundation

/// Fixed S-03b copy that does not depend on a snapshot (PL UX 4.2, 4.7, 9).
extension PlanningViewModel {
    /// "Plan next sprint" | "Plan this sprint": the navigation title, also while loading.
    var title: String { mode == .planNextSprint ? "Plan next sprint" : "Plan this sprint" }
    var closeTitle: String { "Close" }
    /// The bottom toolbar (PL-D2).
    var addOtherTasksTitle: String { "Add other tasks" }
    var addOtherTasksSymbol: String { "text.badge.plus" }
    /// "Choose any task to add to the next sprint" | "… this sprint".
    var addOtherTasksHint: String {
        mode == .planNextSprint ? "Choose any task to add to the next sprint" : "Choose any task to add to this sprint"
    }
    var addTitle: String { "Add" }
    var skipTitle: String { "Skip" }
    var alertRetryTitle: String { "Try Again" }
    var alertDismissTitle: String { "OK" }
    /// SF Symbols of the message rows (PL UX 4.6).
    var nothingDueSymbol: String { "calendar" }
    var allHandledSymbol: String { "checkmark.circle" }
    var noTasksSymbol: String { "tray" }
}
