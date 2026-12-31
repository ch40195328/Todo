import Foundation

/// Where a task sits relative to the current sprint. Pure. TSD BT 6.7 (shared with the SP TSD).
enum SprintPlacementPolicy {
    /// Open and membership start == current start: `.thisSprint`; open and == current next start:
    /// `.nextSprint`; done and == current start: `.doneInThisSprint`; done otherwise: `.completed`;
    /// open and no membership: `.none`. `currentSprint == nil` (no schedule): open `.none`, done `.completed`.
    static func placement(of task: Task, currentSprint: Sprint?) -> SprintPlacement {
        fatalError("Iteration 2 stub")
    }
}
