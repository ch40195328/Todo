import Foundation

/// Fixed S-04 copy (SP UX 4.1 to 4.4; APP-FLOW S-04).
extension AddTasksPickerViewModel {
    var title: String { "Add tasks" }
    var cancelTitle: String { "Cancel" }
    /// Shown in place of "Cancel" in the empty states, and as the planning variant's trailing item.
    var closeTitle: String { "Close" }
    /// The segmented control's VoiceOver label (SP UX 4.4).
    var segmentLabel: String { "Add to" }
    var thisSprintTitle: String { "This sprint" }
    var nextSprintTitle: String { "Next sprint" }
    /// SF Symbol of the empty state.
    var emptyStateSymbol: String { "tray" }

    var alertRetryTitle: String { "Try Again" }
    var alertDismissTitle: String { "OK" }

    /// O-5, action variant (APP-FLOW O-5).
    static let saveErrorAlert = SaveErrorAlert(title: "Couldn't save", message: "Nothing was changed. Try again.")

    static func emptyMessage(for reason: PullEmptyReason) -> String {
        switch reason {
        case .noOpenTasks: "No open tasks yet. Create one with + in My Sprint or My Buckets."
        case .allInSprint: "Nothing to add. Every open task is already in a sprint."
        case .onlyExpired: "Nothing to add. Tasks in Expired need a new deadline first."
        case .inSprintOrExpired: "Nothing to add. Your open tasks are already in a sprint or in Expired."
        }
    }

    /// "1 task added to this sprint", "3 tasks added to next sprint".
    static func addedAnnouncement(count: Int, slot: SprintSlot) -> String {
        let tasks = count == 1 ? "1 task" : "\(count) tasks"
        return "\(tasks) added to \(slot == .thisSprint ? "this sprint" : "next sprint")"
    }
}
