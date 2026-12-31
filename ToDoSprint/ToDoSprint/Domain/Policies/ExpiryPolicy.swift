import Foundation

/// The Expired bucket rules. Pure; `today` is a parameter. TSD EX 6.1 to 6.3 (contract of SP TSD 6.8).
enum ExpiryPolicy {
    /// EX TSD 6.1. Applies when `status == .open`, `expiredOn == nil`, the deadline is Firm or Soft and
    /// `deadline.day < today`: `expiredOn = deadline.day`, `sprintMembership = nil` (AC-23, SP AC-36);
    /// status stays `.open`; nothing else changes (AC-6). Otherwise unchanged (Someday AC-2, done AC-3,
    /// due today or later AC-4, AC-36). Never clears `expiredOn` (AC-33). Idempotent.
    /// A nil membership carries no count, so the carried count is 0 from here on (SC AC-50).
    static func expire(_ task: Task, today: CalendarDay) -> Task {
        guard task.status == .open,
              task.expiredOn == nil,
              let day = task.deadline.day,
              day < today
        else { return task }
        var expired = task
        expired.expiredOn = day
        expired.sprintMembership = nil
        return expired
    }

    /// EX TSD 6.2. Not in Expired: `.notExpired`. `.plusOneDay` today + 1, `.plusOneWeek` today + 7
    /// (AC-37); `.chosen(d)` with `d < today`: `.dateInPast` (AC-10), today allowed, no maximum;
    /// `.someday`: no date (AC-26). Result: `.firm(day)` / `.soft(day)` by kind (AC-27) or `.someday`;
    /// `expiredOn = nil`; membership stays nil; title, effort, bucket, status, offer and planning memory
    /// unchanged (AC-9).
    static func extend(_ task: Task, request: ExtendRequest, today: CalendarDay) -> Result<Task, ExtendError> {
        guard isInExpired(task) else { return .failure(.notExpired) }
        let deadline: Deadline
        switch request {
        case .someday:
            deadline = .someday
        case .dated(let kind, let date):
            let day: CalendarDay
            switch date {
            case .plusOneDay: day = today.adding(days: 1)
            case .plusOneWeek: day = today.adding(days: 7)
            case .chosen(let chosen):
                guard chosen >= today else { return .failure(.dateInPast) }
                day = chosen
            }
            deadline = kind == .firm ? .firm(day) : .soft(day)
        }
        var extended = task
        extended.deadline = deadline
        extended.expiredOn = nil
        extended.sprintMembership = nil
        return .success(extended)
    }

    /// EX TSD 6.3: `status == .open && expiredOn != nil`. The only definition of "in Expired".
    static func isInExpired(_ task: Task) -> Bool {
        task.status == .open && task.expiredOn != nil
    }

    /// EX TSD 6.3: nil when not in Expired; `n = deadline.day.days(to: today)`; `n >= 1`: `.days(n)`;
    /// `n <= 0`: `.notCounted` (AC-51). The saved deadline day is used; `expiredOn` stands in for it
    /// only if the deadline has no day (never written, defensive).
    static func overdueAge(_ task: Task, today: CalendarDay) -> OverdueAge? {
        guard isInExpired(task), let day = task.deadline.day ?? task.expiredOn else { return nil }
        let count = day.days(to: today)
        return count >= 1 ? .days(count) : .notCounted
    }

    /// EX TSD 6.3: today + 1 and today + 7 (AC-37).
    static func quickDays(today: CalendarDay) -> ExtendQuickDays {
        ExtendQuickDays(plusOneDay: today.adding(days: 1), plusOneWeek: today.adding(days: 7))
    }
}
