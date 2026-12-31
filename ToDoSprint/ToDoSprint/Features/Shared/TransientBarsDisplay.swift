import Foundation

/// One undo toast (O-1). TSD BT 8.5.
struct UndoToastDisplay: Identifiable, Hashable, Sendable {
    let id: TransientBarID
    /// "Deleted “Call bank”", "Deleted “Work” and 5 tasks", "Marked done".
    let message: String
    /// Posted with "Undo available" (high priority); nil when the caller posts its own.
    let accessibilityAnnouncement: String?
}

/// The O-2 offer. TSD BT 8.5.
struct SprintOfferDisplay: Identifiable, Hashable, Sendable {
    let id: TransientBarID
    /// "Due Thu 10 Jan, inside this sprint."
    let message: String
    /// "Add to this sprint".
    let buttonTitle: String
}
