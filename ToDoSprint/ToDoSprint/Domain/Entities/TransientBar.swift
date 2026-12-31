import Foundation

struct TransientBarID: Hashable, Sendable {
    let rawValue: UUID
}

/// One bar of the app-level overlay: an undo toast (O-1), the "Add to this sprint?" offer (O-2) or the
/// extend confirmation (O-6). TSD BT 2.
struct TransientBar: Identifiable, Hashable, Sendable {
    let id: TransientBarID
    let kind: Kind

    enum Kind: Hashable, Sendable {
        /// O-1.
        case undo(UndoPayload)
        /// O-2.
        case sprintOffer(taskID: TaskID, deadlineDay: CalendarDay, context: SprintOfferContext)
        /// O-6, EX TSD: "Back in Work, due Wed 16 Jan." / "Back in Work, no deadline."
        case extendConfirmation(bucketName: String, deadline: Deadline)

        var tag: TransientBarKindTag {
            switch self {
            case .undo: .undo
            case .sprintOffer: .sprintOffer
            case .extendConfirmation: .extendConfirmation
            }
        }
    }
}

/// TSD BT 2.
enum TransientBarKindTag: Hashable, Sendable {
    case undo
    case sprintOffer
    case extendConfirmation
}

/// Where the offer was raised. TSD BT 2.
enum SprintOfferContext: Hashable, Sendable {
    case taskEditor
    /// After an extension from Expired (EX TSD 5.4 step 6): "Back in Work, due Thu 10 Jan, inside this sprint."
    case extend(bucketName: String)
}

/// How long a bar lives. From `TransientBarTimingPolicy`. TSD BT 2.
struct TransientBarWindow: Hashable, Sendable {
    /// Nil means no timeout.
    let timeout: Duration?
    let endsOnDataChange: Bool
}
