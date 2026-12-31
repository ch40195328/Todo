import Foundation

/// Where a task row is shown. TSD BT 8.0, iteration 3 subset (no sprint check).
enum TaskRowContext: Hashable, Sendable {
    case myBuckets
    case mySprint
    case picker
    /// S-10 rows (EX TSD 8.1): no badge, no carried text, Mark done, never Add to sprint (EX AC-30).
    case expired
}

/// One task row, identical in every list (AC-26). TSD BT 8.0, iteration 2 subset.
struct TaskRowDisplay: Identifiable, Hashable, Sendable {
    let id: TaskID
    /// Never truncated by the View.
    let title: String
    /// "2h", "10h+".
    let effortText: String
    /// "Thu 10 Jan"; nil for Someday.
    let deadlineText: String?
    /// "Firm" or nil (AC-26).
    let firmLabel: String?
    /// The BT UX 2 meta line: "2h · Firm · Due Thu 10 Jan", "1h · Someday"; My Sprint and the picker
    /// add the bucket name (SP UX 3.3, 4.1).
    let metaText: String
    /// "This sprint" | "Next sprint" | nil; `.myBuckets` only (AC-29, AC-37).
    let badgeText: String?
    /// "Carried once" | "Carried 2 times" | nil; `.mySprint` only, when `carriedCount > 0` (SP AC-40).
    let carriedText: String?
    /// `.myBuckets`: placement `.none` or `.thisSprint`; `.mySprint`: `.thisSprint`; `.picker`: false.
    /// Never for `.nextSprint` (AC-42, SP AC-52).
    let canMarkDone: Bool
    /// `.mySprint` and `.doneInThisSprint` only.
    let canMarkNotDone: Bool
    /// `.myBuckets` and placement `.none` only (AC-38).
    let canAddToSprint: Bool
    /// "Call bank. 2 hours, Firm, due Thursday 10 January."
    let accessibilityLabel: String
}

/// Pure mapper from a placed task to its row. TSD BT 8.0.
enum TaskRowDisplayMapper {
    /// `.myBuckets` rows are Track 1's (badge, done button, Add to sprint); `.mySprint` and `.picker` rows
    /// are Track 2's (`SprintRowDisplayMapper`). Both start from `baseDisplay`.
    static func display(
        for placedTask: PlacedTask,
        today: CalendarDay,
        context: TaskRowContext,
        locale: Locale
    ) -> TaskRowDisplay {
        switch context {
        case .myBuckets:
            return myBucketsDisplay(for: placedTask, today: today, locale: locale)
        case .mySprint, .picker:
            return SprintRowDisplayMapper.display(for: placedTask, today: today, context: context, locale: locale)
        case .expired:
            return expiredDisplay(for: placedTask, today: today, locale: locale)
        }
    }

    /// BT TSD 8.0 `.expired` column: no badge, no carried text, `canMarkDone` true, `canMarkNotDone` and
    /// `canAddToSprint` false (EX AC-30). Track B.
    static func expiredDisplay(for placedTask: PlacedTask, today: CalendarDay, locale: Locale) -> TaskRowDisplay {
        fatalError("Iteration 3 stub")
    }

    /// BT TSD 8.0 `.myBuckets` column: the sprint badge by placement ("This sprint" / "Next sprint",
    /// AC-29, AC-37), read last by VoiceOver; Mark done for `.none` and `.thisSprint`, never for
    /// `.nextSprint` (AC-42); Add to sprint for `.none` only (AC-38). No carried text (SC-D3).
    static func myBucketsDisplay(for placedTask: PlacedTask, today: CalendarDay, locale: Locale) -> TaskRowDisplay {
        let base = baseDisplay(for: placedTask, today: today, context: .myBuckets, locale: locale)
        let badge: String? = switch placedTask.placement {
        case .thisSprint: "This sprint"
        case .nextSprint: "Next sprint"
        case .none, .doneInThisSprint, .completed: nil
        }
        return TaskRowDisplay(
            id: base.id,
            title: base.title,
            effortText: base.effortText,
            deadlineText: base.deadlineText,
            firmLabel: base.firmLabel,
            metaText: base.metaText,
            badgeText: badge,
            carriedText: nil,
            canMarkDone: placedTask.placement == .none || placedTask.placement == .thisSprint,
            canMarkNotDone: false,
            canAddToSprint: placedTask.placement == .none,
            accessibilityLabel: badge.map { "\(base.accessibilityLabel) \($0)." } ?? base.accessibilityLabel
        )
    }

    /// The shared row text (AC-26). Not a stub: both tracks build on it.
    static func baseDisplay(
        for placedTask: PlacedTask,
        today: CalendarDay,
        context: TaskRowContext,
        locale: Locale
    ) -> TaskRowDisplay {
        let task = placedTask.task
        let effortText = TaskTextFormat.effortShort(task.effort)
        let kindText = TaskTextFormat.kindName(task.deadline.kind)
        let deadlineText = task.deadline.day.map { DayFormatter.short($0, locale: locale) }

        var meta = [effortText, kindText]
        if let deadlineText {
            meta.append("Due \(deadlineText)")
        }

        let spokenDeadline = task.deadline.day.map { "due \(DayFormatter.long($0, locale: locale))" }
            ?? "no deadline"
        let accessibilityLabel = "\(task.title). \(TaskTextFormat.effortSpoken(task.effort)), \(kindText), \(spokenDeadline)."

        return TaskRowDisplay(
            id: task.id,
            title: task.title,
            effortText: effortText,
            deadlineText: deadlineText,
            firmLabel: task.deadline.kind == .firm ? "Firm" : nil,
            metaText: meta.joined(separator: " · "),
            badgeText: nil,
            carriedText: nil,
            canMarkDone: false,
            canMarkNotDone: false,
            canAddToSprint: false,
            accessibilityLabel: accessibilityLabel
        )
    }
}
