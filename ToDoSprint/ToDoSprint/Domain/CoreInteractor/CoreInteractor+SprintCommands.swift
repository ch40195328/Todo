import Foundation

/// Sprint commands shared by several feature protocols (SP TSD 5.1, 5.5): one method satisfies the
/// identical requirement in `BucketDetailInteractor`, `TaskEditorInteractor` and `MySprintInteractor`.
/// Each write is followed by `recordDataChange()`; none shows a toast. Track 2.
extension CoreInteractor {
    /// SP TSD 5.5 "Add one" (AC-14, AC-16, AC-17, AC-34, AC-43, AC-44): `SprintMembershipPolicy.pull`;
    /// `.unchanged` and guard errors write nothing. Also accepts the O-2 offer's slot.
    /// Throws `TaskActionError`, `PersistenceError`.
    func addToSprint(_ taskID: TaskID, slot: SprintSlot) async throws {
        fatalError("Iteration 2 stub")
    }

    /// SP TSD 5.5 "Send back" (AC-25, AC-49, AC-64, AC-65): membership nil, count 0; no toast.
    /// Throws `TaskActionError`, `PersistenceError`.
    func sendBackToBucket(_ taskID: TaskID) async throws {
        fatalError("Iteration 2 stub")
    }

    /// SP TSD 5.5 "Mark not done" (AC-31, AC-48). Throws `TaskActionError`, `PersistenceError`.
    func markNotDone(_ taskID: TaskID) async throws {
        fatalError("Iteration 2 stub")
    }

    /// BT TSD 5.3 "Create task" step 5 (origin `.mySprint`, AC-19 to AC-22): returns `task` with
    /// `SprintMembership(sprintStart: current.start, carriedCount: 0)`; nothing is written here.
    /// Throws `TaskActionError.noActiveSprint`, `PersistenceError`.
    func placeInActiveSprint(_ task: Task) async throws -> Task {
        fatalError("Iteration 2 stub")
    }
}
