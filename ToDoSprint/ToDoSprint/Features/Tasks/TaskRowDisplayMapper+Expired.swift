import Foundation

/// The S-10 row text (EX TSD 8.1; EX UX 2). Track B.
extension TaskRowDisplayMapper {
    /// BT TSD 8.0 `.expired` column: no badge, no carried text, `canMarkDone` true, `canMarkNotDone` and
    /// `canAddToSprint` false (EX AC-30). The meta line names the passed date without "Due" and the
    /// original bucket: "2h · Firm · Mon 7 Jan · from Work" (EX AC-6). The accessibility label leaves the
    /// overdue text to `ExpiredTaskRowDisplayMapper`: "Submit expenses. 2 hours, Firm, deadline Monday
    /// 7 January, from Work."
    static func expiredDisplay(for placedTask: PlacedTask, today: CalendarDay, locale: Locale) -> TaskRowDisplay {
        let base = baseDisplay(for: placedTask, today: today, context: .expired, locale: locale)
        let task = placedTask.task
        let kindText = TaskTextFormat.kindName(task.deadline.kind)
        var meta = [base.effortText, kindText]
        var spoken = [TaskTextFormat.effortSpoken(task.effort), kindText]
        if let day = task.deadline.day {
            meta.append(DayFormatter.short(day, locale: locale))
            spoken.append("deadline \(DayFormatter.long(day, locale: locale))")
        }
        meta.append("from \(placedTask.bucketName)")
        spoken.append("from \(placedTask.bucketName)")
        return TaskRowDisplay(
            id: base.id,
            title: base.title,
            effortText: base.effortText,
            deadlineText: base.deadlineText,
            firmLabel: base.firmLabel,
            metaText: meta.joined(separator: " · "),
            badgeText: nil,
            carriedText: nil,
            canMarkDone: true,
            canMarkNotDone: false,
            canAddToSprint: false,
            accessibilityLabel: "\(task.title). \(spoken.joined(separator: ", "))."
        )
    }
}
