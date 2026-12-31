import Foundation

/// One edit-mode or expired-mode button of S-05 / S-12 (BT TSD 8.4; APP-FLOW S-05 item 5, S-12).
enum EditorAction: Hashable, Sendable {
    case markDone
    case markNotDone
    /// An inline `Menu` with the two slots (O-3, AC-38).
    case addToSprint
    case sendBackToBucket
    /// S-12 "Extend…": pushes S-11; the only way to change the deadline (EX AC-40, AC-49).
    case extend
    case delete

    /// The command a plain button sends; nil for `.addToSprint`, whose menu sends the chosen slot, and
    /// for `.extend`, which pushes S-11.
    var command: EditorCommand? {
        switch self {
        case .markDone: .markDone
        case .markNotDone: .markNotDone
        case .addToSprint: nil
        case .sendBackToBucket: .sendBackToBucket
        case .extend: nil
        case .delete: .delete
        }
    }
}

/// What an edit-mode button does when tapped; `.addToSprint` carries the chosen slot.
enum EditorCommand: Hashable, Sendable {
    case markDone
    case markNotDone
    case addToSprint(SprintSlot)
    case sendBackToBucket
    case delete
}

/// One edit-mode button as the View lays it out: a full-width row at least 44pt tall.
struct EditorActionDisplay: Identifiable, Hashable, Sendable {
    let action: EditorAction
    /// "Mark done", "Add to sprint", "Send back to bucket", "Mark not done", "Delete".
    let title: String
    /// "Delete, Call bank" for Delete; the title otherwise.
    let accessibilityLabel: String
    /// Delete uses the destructive role (BT UX 6).
    let isDestructive: Bool

    var id: EditorAction { action }
}

/// The action list by placement (BT TSD 8.4 table; AC-42: no Mark done for a Next sprint task;
/// decided 2026-12-28: no Send back for a done task). Pure.
enum EditorActionTable {
    static func actions(for placement: SprintPlacement) -> [EditorAction] {
        switch placement {
        case .none: [.markDone, .addToSprint, .delete]
        case .thisSprint: [.markDone, .sendBackToBucket, .delete]
        case .nextSprint: [.sendBackToBucket, .delete]
        case .doneInThisSprint: [.markNotDone, .delete]
        case .completed: [.delete]
        }
    }

    /// In Expired: `[.extend, .markDone, .delete]`, Delete not destructive (EX TSD 8.3; EX AC-30). Track B.
    static func expiredActions() -> [EditorAction] {
        fatalError("Iteration 3 stub")
    }
}
