import Foundation

/// The edit-mode buttons of S-05 (BT TSD 8.4; BT UX 6 item 6) and the pure step that sends one to the
/// interactor. The ViewModel applies the outcome to its own state.
extension TaskEditorViewModel {
    /// How an edit-mode command ended.
    enum ActionOutcome: Equatable {
        case applied
        /// The task is gone or no longer fits the action (deleted elsewhere, a guard, SP TSD 9.2): silent.
        case notApplicable
        /// O-5 action variant.
        case writeFailed
    }

    /// Edit mode by placement; expired mode `[.extend, .markDone, .delete]` (EX TSD 8.3). Empty until the
    /// task has loaded.
    var actions: [EditorActionDisplay] {
        if isExpiredMode {
            guard baseline != nil else { return [] }
            return EditorActionTable.expiredActions().map(display(for:))
        }
        guard case .edit = mode, let placement else { return [] }
        return EditorActionTable.actions(for: placement).map(display(for:))
    }

    /// "Add to this sprint" / "Add to next sprint" in the inline `Menu` (O-3, AC-38).
    var addToSprintChoices: [(slot: SprintSlot, title: String)] {
        [(.thisSprint, AddToSprintDialogCopy.thisSprintTitle), (.nextSprint, AddToSprintDialogCopy.nextSprintTitle)]
    }

    /// O-5 for an action with no typed text (APP-FLOW O-5).
    var actionErrorMessage: String { "Nothing was changed. Try again." }

    static func perform(
        _ command: EditorCommand,
        taskID: TaskID,
        on interactor: any TaskEditorInteractor
    ) async -> ActionOutcome {
        do {
            switch command {
            case .markDone: try await interactor.markDone(taskID)
            case .markNotDone: try await interactor.markNotDone(taskID)
            case .addToSprint(let slot): try await interactor.addToSprint(taskID, slot: slot)
            case .sendBackToBucket: try await interactor.sendBackToBucket(taskID)
            case .delete: try await interactor.deleteTask(taskID)
            }
            return .applied
        } catch is TaskActionError {
            return .notApplicable
        } catch {
            return .writeFailed
        }
    }

    private func display(for action: EditorAction) -> EditorActionDisplay {
        let title = Self.title(for: action)
        // "Delete, Call bank" with the saved title (BT UX 6 accessibility); in S-12 every action names
        // the task: "Extend deadline, Submit expenses" (EX UX 6.5).
        let savedTitle = baseline?.title ?? ""
        let spokenTitle = action == .extend ? "Extend deadline" : title
        let namesTask = !savedTitle.isEmpty && (action == .delete || isExpiredMode)
        return EditorActionDisplay(
            action: action,
            title: title,
            accessibilityLabel: namesTask ? "\(spokenTitle), \(savedTitle)" : spokenTitle,
            // Neutral Delete in Expired, not red (EX AC-22).
            isDestructive: action == .delete && !isExpiredMode
        )
    }

    private static func title(for action: EditorAction) -> String {
        switch action {
        case .markDone: "Mark done"
        case .markNotDone: "Mark not done"
        case .addToSprint: AddToSprintDialogCopy.title
        case .sendBackToBucket: "Send back to bucket"
        case .extend: "Extend…"
        case .delete: "Delete"
        }
    }
}
