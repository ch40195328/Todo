import Foundation

/// Rows in My Sprint (`.mySprint`) and in the Add tasks picker (`.picker`): badge-free meta line, carried text,
/// done button state per placement (SP UX 3.2 to 3.4, BT AC-42, SP AC-52, AC-65). Track 2 owns this file.
enum SprintRowDisplayMapper {
    /// Meta line "2h · Firm · Due Thu 10 Jan · Work", plus "Carried 2 times" in My Sprint (AC-13, AC-40).
    /// `.mySprint`: done button on This sprint rows only, un-done on Done rows (AC-31, AC-52).
    /// `.picker`: no done button, no badge (SP UX 4.1). VoiceOver "Call bank. 2 hours, Firm, due
    /// Thursday 10 January. Work, carried 2 times."
    static func display(
        for placedTask: PlacedTask,
        today: CalendarDay,
        context: TaskRowContext,
        locale: Locale
    ) -> TaskRowDisplay {
        let base = TaskRowDisplayMapper.baseDisplay(for: placedTask, today: today, context: context, locale: locale)
        let isMySprint = context == .mySprint
        let carriedCount = placedTask.task.sprintMembership?.carriedCount ?? 0
        let carriedText = isMySprint ? carriedDescription(carriedCount) : nil

        var meta = [base.metaText, placedTask.bucketName]
        var spoken = placedTask.bucketName
        if let carriedText {
            meta.append(carriedText)
            spoken += ", \(carriedText.lowercased())"
        }

        return TaskRowDisplay(
            id: base.id,
            title: base.title,
            effortText: base.effortText,
            deadlineText: base.deadlineText,
            firmLabel: base.firmLabel,
            metaText: meta.joined(separator: " · "),
            badgeText: nil,
            carriedText: carriedText,
            canMarkDone: isMySprint && placedTask.placement == .thisSprint,
            canMarkNotDone: isMySprint && placedTask.placement == .doneInThisSprint,
            canAddToSprint: false,
            accessibilityLabel: "\(base.accessibilityLabel) \(spoken)."
        )
    }

    /// A `.picker` row. Picker rows never depend on today (Expired tasks are never candidates, and
    /// `PullCandidatesSnapshot` carries no day), so the shared mapper gets a fixed reference day.
    static func pickerDisplay(for placedTask: PlacedTask, locale: Locale) -> TaskRowDisplay {
        display(for: placedTask, today: CalendarDay(dayNumber: 0), context: .picker, locale: locale)
    }

    /// "Carried once", "Carried 2 times"; nil when never carried.
    static func carriedDescription(_ count: Int) -> String? {
        switch count {
        case ..<1: nil
        case 1: "Carried once"
        default: "Carried \(count) times"
        }
    }
}
