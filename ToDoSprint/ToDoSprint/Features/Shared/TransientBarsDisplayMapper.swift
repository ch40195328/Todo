import Foundation

/// O-1, O-2 and O-6 wording by bar (APP-FLOW O-1, O-2, O-6; BT UX 9; BT TSD 8.5). Pure.
enum TransientBarsDisplayMapper {
    /// Undo toasts, oldest first, with the text VoiceOver announces after a restore.
    static func toasts(from bars: [TransientBar]) -> [(toast: UndoToastDisplay, restoredText: String)] {
        bars.compactMap { bar in
            guard case .undo(let payload) = bar.kind else { return nil }
            let message = message(for: payload)
            let toast = UndoToastDisplay(id: bar.id, message: message, accessibilityAnnouncement: announcement(for: payload))
            return (toast, restoredText(for: payload))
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

    /// The newest O-6 bar: "Back in Work, due Wed 16 Jan." / "Back in Work, no deadline."; spoken
    /// "Back in Work, due Wednesday 16 January." (EX UX 7.3). Track B.
    static func confirmation(from bars: [TransientBar], locale: Locale) -> ExtendConfirmationDisplay? {
        for bar in bars.reversed() {
            guard case .extendConfirmation(let bucketName, let deadline) = bar.kind else { continue }
            let short = deadline.day.map { DayFormatter.short($0, locale: locale) }
            let long = deadline.day.map { DayFormatter.long($0, locale: locale) }
            return ExtendConfirmationDisplay(
                id: bar.id,
                message: confirmationMessage(bucketName: bucketName, day: short),
                accessibilityAnnouncement: confirmationMessage(bucketName: bucketName, day: long)
            )
        }
        return nil
    }

    private static func confirmationMessage(bucketName: String, day: String?) -> String {
        day.map { "Back in \(bucketName), due \($0)." } ?? "Back in \(bucketName), no deadline."
    }

    /// "Deleted “Call bank”"; "Deleted “Work”" / "… and 1 task" / "… and 5 tasks" (open tasks of the
    /// payload, as in O-4); "Marked done"; "Added to next sprint" / "Added to this sprint";
    /// "Skipped “Tax return”".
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
        case .acceptedSuggestion(_, _, _, let slot):
            return slot == .nextSprint ? "Added to next sprint" : "Added to this sprint"
        case .skippedSuggestion(_, let title, _):
            return "Skipped “\(title)”"
        }
    }

    /// "Restored Call bank" / "Restored Work" (BT UX 9 O-1); "Tax return, back in suggestions." (PL UX 4.7).
    static func restoredText(for payload: UndoPayload) -> String {
        switch payload {
        case .deletedTask(let task), .completedOutsideSprint(let task): "Restored \(task.title)"
        case .deletedBucket(let bucket, _, _): "Restored \(bucket.name)"
        case .acceptedSuggestion(_, let title, _, _), .skippedSuggestion(_, let title, _): "\(title), back in suggestions."
        }
    }

    /// The toast's own announcement; nil for the planning toasts, whose screen posts one combined
    /// announcement (PL TSD 8.3, BT TSD 8.5).
    private static func announcement(for payload: UndoPayload) -> String? {
        switch payload {
        case .acceptedSuggestion, .skippedSuggestion: nil
        case .deletedTask, .deletedBucket, .completedOutsideSprint: message(for: payload)
        }
    }

    /// Editor form: "Due Thu 10 Jan, inside this sprint."; Extend form: "Back in Work, due Thu 10 Jan,
    /// inside this sprint." (BT TSD 8.5; EX UX 7.2).
    private static func offerMessage(day: String, context: SprintOfferContext) -> String {
        switch context {
        case .taskEditor: "Due \(day), inside this sprint."
        case .extend(let bucketName): "Back in \(bucketName), due \(day), inside this sprint."
        }
    }
}
