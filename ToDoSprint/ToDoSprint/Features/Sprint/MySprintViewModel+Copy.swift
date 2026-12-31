import Foundation

/// Fixed S-02 copy (SP UX 3.1, 3.3 to 3.6).
extension MySprintViewModel {
    var title: String { "My Sprint" }

    /// SF Symbol for the full-empty state (SP UX 3.6).
    var emptyStateSymbol: String { "checklist" }

    /// The "+" toolbar label and the empty-state button.
    var newTaskTitle: String { "New task" }
    /// The toolbar button label (symbol `text.badge.plus`) and the empty-state button.
    var addExistingTitle: String { "Add existing tasks" }

    var thisSprintSectionTitle: String { "This sprint" }
    var doneSectionTitle: String { "Done" }

    var editActionTitle: String { "Edit" }
    var markDoneActionTitle: String { "Mark done" }
    var markNotDoneActionTitle: String { "Mark not done" }
    var sendBackActionTitle: String { "Send back to bucket" }
    var deleteActionTitle: String { "Delete" }

    var alertRetryTitle: String { "Try Again" }
    var alertDismissTitle: String { "OK" }
}
