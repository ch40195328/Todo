import Foundation

/// Fixed S-02 copy (SP UX 3.1, 3.3 to 3.6) and the per-row texts.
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

    /// The done button label: "Mark done, Call bank" / "Mark not done, Call bank" (SP UX 3.3, 3.5).
    func doneButtonLabel(for row: TaskRowDisplay) -> String {
        "\(row.canMarkNotDone ? markNotDoneActionTitle : markDoneActionTitle), \(row.title)"
    }

    /// What the task editor opens with for a sheet; nil for the picker and the wrap-up flow.
    func editorLaunch(for sheet: MySprintSheet) -> TaskEditorLaunch? {
        switch sheet {
        case .newTask: TaskEditorLaunch(mode: .new(.mySprint))
        case .editTask(let taskID): TaskEditorLaunch(mode: .edit(taskID))
        case .addTasks, .wrapUp: nil
        }
    }

    /// O-5, action variant (APP-FLOW O-5).
    static let saveErrorAlert = SaveErrorAlert(title: "Couldn't save", message: "Nothing was changed. Try again.")

    static func markedDoneText(_ placed: PlacedTask) -> String { "\(placed.task.title), marked done" }
    static func markedNotDoneText(_ placed: PlacedTask) -> String { "\(placed.task.title), marked not done" }
    static func sentBackText(_ placed: PlacedTask) -> String { "\(placed.task.title), sent back to \(placed.bucketName)" }

    /// A This sprint or Next sprint row (the rows that can be sent back, AC-65).
    static func sprintRow(_ taskID: TaskID, in snapshot: MySprintSnapshot) -> PlacedTask? {
        (snapshot.thisSprintTasks + snapshot.nextSprintTasks).first { $0.task.id == taskID }
    }
}
