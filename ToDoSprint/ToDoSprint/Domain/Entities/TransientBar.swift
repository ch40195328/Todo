import Foundation

struct TransientBarID: Hashable, Sendable {
    let rawValue: UUID
}

/// One bar of the app-level overlay: an undo toast (O-1) or the "Add to this sprint?" offer (O-2).
/// TSD BT 2, iteration 2 subset (the O-6 extend confirmation comes with Expired).
struct TransientBar: Identifiable, Hashable, Sendable {
    let id: TransientBarID
    let kind: Kind

    enum Kind: Hashable, Sendable {
        /// O-1.
        case undo(UndoPayload)
        /// O-2.
        case sprintOffer(taskID: TaskID, deadlineDay: CalendarDay, context: SprintOfferContext)

        var tag: TransientBarKindTag {
            switch self {
            case .undo: .undo
            case .sprintOffer: .sprintOffer
            }
        }
    }
}

/// TSD BT 2, iteration 2 subset (no `extendConfirmation`).
enum TransientBarKindTag: Hashable, Sendable {
    case undo
    case sprintOffer
}

/// Where the offer was raised. TSD BT 2, iteration 2 subset (no `extend`).
enum SprintOfferContext: Hashable, Sendable {
    case taskEditor
}

/// How long a bar lives. From `TransientBarTimingPolicy`. TSD BT 2.
struct TransientBarWindow: Hashable, Sendable {
    /// Nil means no timeout.
    let timeout: Duration?
    let endsOnDataChange: Bool
}
