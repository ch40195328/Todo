import Foundation

/// How long ago an expired task was due (EX TSD 2; EX 3.4).
enum OverdueAge: Hashable, Sendable {
    /// Whole days since the deadline day, >= 1.
    case days(Int)
    /// Day count <= 0: only after a clock or time zone set back (EX AC-33, AC-51).
    case notCounted
}

/// One S-10 row source. EX TSD 2.
struct ExpiredTaskItem: Hashable, Sendable {
    let task: Task
    /// The original bucket (EX 3.2).
    let bucketName: String
    let overdue: OverdueAge
}

/// What S-10 lists. EX TSD 2.
struct ExpiredListSnapshot: Hashable, Sendable {
    let today: CalendarDay
    /// Ordered (EX TSD 6.4); empty: S-10 pops (EX AC-34).
    let items: [ExpiredTaskItem]
}

/// The two S-11 quick options, counted from today (EX AC-37). EX TSD 2.
struct ExtendQuickDays: Hashable, Sendable {
    /// today + 1.
    let plusOneDay: CalendarDay
    /// today + 7.
    let plusOneWeek: CalendarDay
}

/// What S-11 shows. Deliberately no suggested date (EX AC-25). EX TSD 2.
struct ExtendSnapshot: Hashable, Sendable {
    let today: CalendarDay
    let taskID: TaskID
    /// DX-2 task line.
    let title: String
    /// The starting segment (EX AC-27).
    let currentKind: DatedDeadlineKind
    /// "was due Mon 7 Jan" (DX-2).
    let expiredDeadlineDay: CalendarDay
    let bucketName: String
    let quickDays: ExtendQuickDays
    /// Today; no maximum (EX 3.6).
    let earliestDay: CalendarDay
}
