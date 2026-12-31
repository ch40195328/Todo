import Foundation

/// O-1 and O-2 wording by bar (APP-FLOW O-1, O-2; BT UX 9; BT TSD 8.5). Pure.
enum TransientBarsDisplayMapper {
    /// Undo toasts, oldest first, with the text VoiceOver announces after a restore.
    static func toasts(from bars: [TransientBar]) -> [(toast: UndoToastDisplay, restoredText: String)] {
        bars.compactMap { bar in
            guard case .undo(let payload) = bar.kind else { return nil }
            let message = message(for: payload)
            return (UndoToastDisplay(id: bar.id, message: message, accessibilityAnnouncement: message), restoredText(for: payload))
        }
    }

    /// The newest offer (only one is raised per save), with its spoken form:
    /// "Due Thursday 10 January, inside this sprint.".
    static func offer(from bars: [TransientBar], locale: Locale) -> (offer: SprintOfferDisplay, spoken: String)? {
        for bar in bars.reversed() {
            guard case .sprintOffer(_, let day, let context) = bar.kind else { continue }
            let display = SprintOfferDisplay(
                id: bar.id,
                message: offerMessage(day: DayFormatter.short(day, locale: locale), context: context),
                buttonTitle: "Add to this sprint"
            )
            return (display, offerMessage(day: DayFormatter.long(day, locale: locale), context: context))
        }
        return nil
    }

    /// The newest O-6 bar: "Back in Work, due Wed 16 Jan." / "Back in Work, no deadline." Track B.
    static func confirmation(from bars: [TransientBar], locale: Locale) -> ExtendConfirmationDisplay? {
        fatalError("Iteration 3 stub")
    }

    /// "Deleted “Call bank”"; "Deleted “Work”" / "… and 1 task" / "… and 5 tasks" (open tasks of the
    /// payload, as in O-4); "Marked done".
    static func message(for payload: UndoPayload) -> String {
        switch payload {
        case .deletedTask(let task):
            return "Deleted “\(task.title)”"
        case .deletedBucket(let bucket, let tasks, _):
            let open = tasks.filter { $0.status == .open }.count
            switch open {
            case 0: return "Deleted “\(bucket.name)”"
            case 1: return "Deleted “\(bucket.name)” and 1 task"
            default: return "Deleted “\(bucket.name)” and \(open) tasks"
            }
        case .completedOutsideSprint:
            return "Marked done"
        }
    }

    /// "Restored Call bank" / "Restored Work" (BT UX 9 O-1).
    static func restoredText(for payload: UndoPayload) -> String {
        switch payload {
        case .deletedTask(let task), .completedOutsideSprint(let task): "Restored \(task.title)"
        case .deletedBucket(let bucket, _, _): "Restored \(bucket.name)"
        }
    }

    /// Editor form: "Due Thu 10 Jan, inside this sprint."; Extend form: "Back in Work, due Thu 10 Jan,
    /// inside this sprint." (BT TSD 8.5; EX UX 7.2). The Extend form is Track B's (iteration 3 stub).
    private static func offerMessage(day: String, context: SprintOfferContext) -> String {
        switch context {
        case .taskEditor: "Due \(day), inside this sprint."
        case .extend: fatalError("Iteration 3 stub")
        }
    }
}
