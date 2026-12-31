import SwiftUI

/// O-3 "Add to sprint" with exactly "Add to this sprint", "Add to next sprint" and system "Cancel"
/// (BT AC-38, SP AC-43; APP-FLOW O-3). Used from Bucket detail rows: the row UI (Track 1) sets the
/// task and applies the modifier; `onChoose` forwards to the screen's ViewModel, which calls
/// `addToSprint(_:slot:)`. Track 2 owns the dialog. A system `confirmationDialog` (APP-FLOW 1.3).
struct AddToSprintDialog: ViewModifier {
    /// Non-nil presents the dialog for that task; set to nil on Cancel or after a choice.
    @Binding var taskID: TaskID?
    let onChoose: @MainActor (TaskID, SprintSlot) -> Void

    func body(content: Content) -> some View {
        content.confirmationDialog(
            AddToSprintDialogCopy.title,
            isPresented: isPresented,
            titleVisibility: .visible,
            presenting: taskID
        ) { chosenTaskID in
            Button(AddToSprintDialogCopy.thisSprintTitle) { choose(chosenTaskID, .thisSprint) }
            Button(AddToSprintDialogCopy.nextSprintTitle) { choose(chosenTaskID, .nextSprint) }
            Button(AddToSprintDialogCopy.cancelTitle, role: .cancel) { taskID = nil }
        }
    }

    /// Closing the dialog any way (Cancel, tap outside) clears the task.
    private var isPresented: Binding<Bool> {
        Binding(get: { taskID != nil }, set: { presented in if !presented { taskID = nil } })
    }

    private func choose(_ chosenTaskID: TaskID, _ slot: SprintSlot) {
        taskID = nil
        onChoose(chosenTaskID, slot)
    }
}

/// O-3 copy; the context menu and the edit sheet use the same two titles as a submenu.
enum AddToSprintDialogCopy {
    static let title = "Add to sprint"
    static let thisSprintTitle = "Add to this sprint"
    static let nextSprintTitle = "Add to next sprint"
    static let cancelTitle = "Cancel"
}

extension View {
    func addToSprintDialog(
        taskID: Binding<TaskID?>,
        onChoose: @escaping @MainActor (TaskID, SprintSlot) -> Void
    ) -> some View {
        modifier(AddToSprintDialog(taskID: taskID, onChoose: onChoose))
    }
}
