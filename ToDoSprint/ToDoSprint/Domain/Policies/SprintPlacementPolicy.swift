import Foundation

/// Where a task sits relative to the current sprint. Pure. TSD BT 6.7 (shared with the SP TSD).
enum SprintPlacementPolicy {
    /// Open and membership start == current start: `.thisSprint`; open and == current next start:
    /// `.nextSprint`; done and == current start: `.doneInThisSprint`; done otherwise: `.completed`;
    /// open and no membership: `.none`. `currentSprint == nil` (no schedule): open `.none`, done `.completed`.
    /// An open task whose membership names any other sprint (a passed one, before rollover) is `.none`.
    static func placement(of task: Task, currentSprint: Sprint?) -> SprintPlacement {
        let start = task.sprintMembership?.sprintStart
        switch task.status {
        case .done:
            guard let currentSprint, start == currentSprint.start else { return .completed }
            return .doneInThisSprint
        case .open:
            guard let currentSprint, let start else { return .none }
            if start == currentSprint.start { return .thisSprint }
            if start == currentSprint.nextSprintStart { return .nextSprint }
            return .none
        }
    }
}
