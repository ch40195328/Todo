import Foundation

/// Domain -> display for S-03a (SC TSD 9.3; SC UX 2.2 to 2.6, 8). Pure. Track A.
/// Row text follows the shared task row (BT `TaskRowDisplayMapper.baseDisplay`) with the bucket name and
/// the carried marker, as in My Sprint: no done button, no badge (AC-4, SC-D3).
enum SprintCheckDisplayMapper {
    static let title = "Wrap up this sprint"
    static let headerText = "Choose what happens to each unfinished task. Carry moves it to the next sprint now. "
        + "Anything you leave is carried when this sprint ends."
    static let footerText = "Done tasks need no decision."
    static let nextButtonTitle = "Next: plan next sprint"
    static let nextButtonHint = "Undecided tasks stay in this sprint."
    static let nothingLeftTitle = "Nothing left to decide."
    static let planButtonTitle = "Plan next sprint"
    static let planButtonHint = "Opens planning for the next sprint"
    static let closeTitle = "Close"
    static let alertRetryTitle = "Try Again"
    static let alertDismissTitle = "OK"
    /// O-5 action variant (APP-FLOW O-5).
    static let saveErrorAlert = SaveErrorAlert(title: "Couldn't save", message: "Nothing was changed. Try again.")

    static func populated(_ items: [PlacedTask], today: CalendarDay, busy: Set<TaskID>, locale: Locale) -> SprintCheckDisplay {
        SprintCheckDisplay(
            title: title,
            headerText: headerText,
            footerText: footerText,
            rows: items.map { row(for: $0, today: today, isBusy: busy.contains($0.task.id), locale: locale) },
            nextButtonTitle: nextButtonTitle,
            nextButtonHint: nextButtonHint
        )
    }

    static let complete = SprintCheckCompleteDisplay(
        title: nothingLeftTitle,
        planButtonTitle: planButtonTitle,
        planButtonHint: planButtonHint
    )

    /// "2h · Firm · Due Sat 12 Jan · Work"; "1h · Someday · Home · Carried once". VoiceOver "Call bank.
    /// 2 hours, Firm, due Saturday 12 January. Work." plus " Carried once." when carried.
    static func row(for placed: PlacedTask, today: CalendarDay, isBusy: Bool, locale: Locale) -> SprintCheckRowDisplay {
        let base = TaskRowDisplayMapper.baseDisplay(for: placed, today: today, context: .mySprint, locale: locale)
        let carried = SprintRowDisplayMapper.carriedDescription(placed.task.sprintMembership?.carriedCount ?? 0)
        var meta = [base.metaText, placed.bucketName]
        var spoken = "\(base.accessibilityLabel) \(placed.bucketName)."
        if let carried {
            meta.append(carried)
            spoken += " \(carried)."
        }
        return SprintCheckRowDisplay(
            id: placed.task.id,
            title: placed.task.title,
            metaText: meta.joined(separator: " · "),
            firmLabel: base.firmLabel,
            accessibilityLabel: spoken,
            choices: SprintCheckChoice.allCases.map { choice(for: $0, placed: placed) },
            isBusy: isBusy
        )
    }

    static func choice(for choice: SprintCheckChoice, placed: PlacedTask) -> SprintCheckChoiceDisplay {
        let title = choiceTitle(choice)
        let hint = switch choice {
        case .done: "Moves it to Done in this sprint."
        case .carryToNextSprint: "Moves it to the next sprint now."
        case .sendBackToBucket: "Takes it out of the sprint. It stays in \(placed.bucketName)."
        }
        return SprintCheckChoiceDisplay(
            choice: choice,
            title: title,
            accessibilityLabel: "\(title), \(placed.task.title)",
            accessibilityHint: hint
        )
    }

    static func choiceTitle(_ choice: SprintCheckChoice) -> String {
        switch choice {
        case .done: "Done"
        case .carryToNextSprint: "Carry to next sprint"
        case .sendBackToBucket: "Send back to bucket"
        }
    }

    /// "Call bank, marked done" / "…, carried to next sprint" / "…, sent back to Work"; after the last
    /// row, plus " Nothing left to decide.".
    static func announcement(for choice: SprintCheckChoice, placed: PlacedTask, isLast: Bool) -> String {
        let outcome = switch choice {
        case .done: "marked done"
        case .carryToNextSprint: "carried to next sprint"
        case .sendBackToBucket: "sent back to \(placed.bucketName)"
        }
        let text = "\(placed.task.title), \(outcome)"
        return isLast ? "\(text) \(nothingLeftTitle)" : text
    }
}
