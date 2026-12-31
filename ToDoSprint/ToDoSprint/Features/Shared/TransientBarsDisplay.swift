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

/// The O-6 extend confirmation (BT TSD 8.5; EX UX 7.3): one static line, no button, announced once,
/// above live toasts.
struct ExtendConfirmationDisplay: Identifiable, Hashable, Sendable {
    let id: TransientBarID
    /// "Back in Work, due Wed 16 Jan." / "Back in Work, no deadline."
    let message: String
    /// "Back in Work, due Wednesday 16 January." / "Back in Work, no deadline."
    let accessibilityAnnouncement: String
}

/// One VoiceOver announcement the overlay posts at high priority: a new toast ("Deleted “Call bank”.
/// Undo available"), a new offer, or a restore ("Restored Call bank"). A new id for every event, so the
/// same text twice is announced twice.
struct BarAnnouncement: Identifiable, Hashable, Sendable {
    let id: UUID
    let text: String

    init(_ text: String) {
        self.id = UUID()
        self.text = text
    }
}
