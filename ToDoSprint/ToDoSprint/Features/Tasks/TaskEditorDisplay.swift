import Foundation

/// One entry of the effort menu: "1h" ... "9h", "10h+" (AC-8). TSD BT 8.4.
struct EffortOption: Identifiable, Hashable, Sendable {
    let effort: Effort
    /// "2h", "10h+".
    let title: String
    /// "2 hours", "10 hours or more".
    let accessibilityLabel: String

    var id: Int { effort.points }
}

/// One entry of the bucket chip menu, creation order (AC-12, AC-13).
struct BucketOption: Identifiable, Hashable, Sendable {
    let id: BucketID
    let name: String
}

/// O-7 "Discard typed text" (BT UX 9).
struct DiscardPrompt: Hashable, Sendable {
    let title: String
    let discardTitle: String
    let keepEditingTitle: String

    static let newTask = DiscardPrompt(
        title: "Discard this task?", discardTitle: "Discard", keepEditingTitle: "Keep Editing"
    )
    static let editTask = DiscardPrompt(
        title: "Discard your changes?", discardTitle: "Discard Changes", keepEditingTitle: "Keep Editing"
    )
}
