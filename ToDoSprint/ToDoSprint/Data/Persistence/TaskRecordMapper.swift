import Foundation
import os

/// Maps `TaskRecord` <-> `Task` for `SwiftDataTaskManager` (TSD BT 3, SP TSD 3).
/// Day keys are yyyymmdd (`DayKey`); no `Date` is stored for deadlines.
enum TaskRecordMapper {
    /// Nil for a record that cannot map: unknown deadline kind, effort outside `Effort.allowedPoints`,
    /// a Firm or Soft deadline without a valid day key, or a missing bucket. The caller logs and skips it.
    /// A day key in the ignored-offer list that is not a real day is dropped. An expired key on a Someday
    /// task, or one that is not a real day, maps to `expiredOn = nil` and is logged (EX TSD 3, EX AC-2).
    static func task(from record: TaskRecord) -> Task? {
        guard
            let effort = Effort(points: record.effortPoints),
            let bucketID = record.bucketID,
            let deadline = deadline(kindRaw: record.deadlineKindRaw, dayKey: record.deadlineDayKey)
        else { return nil }
        return Task(
            id: TaskID(rawValue: record.id),
            title: record.title,
            effort: effort,
            deadline: deadline,
            bucketID: BucketID(rawValue: bucketID),
            status: status(doneDayKey: record.doneDayKey),
            sprintMembership: membership(sprintStartDayKey: record.sprintStartDayKey, carriedCount: record.carriedCount),
            expiredOn: expiredOn(dayKey: record.expiredDayKey, deadline: deadline),
            ignoredSprintOfferDays: Set(record.ignoredSprintOfferDayKeys.compactMap { DayKey.day(from: $0) }),
            planningMemory: PlanningMemory(
                skipped: days(from: record.planningSkippedDayKeys),
                accepted: days(from: record.planningAcceptedDayKeys)
            ),
            createdAt: record.createdAt
        )
    }

    /// Writes every field of `task`; Someday stores no day key (AC-10). A nil membership writes a nil
    /// start key and a carried count of 0 (SP TSD 3, AC-49). Ignored offer days and planning memory keys
    /// are written sorted.
    static func write(_ task: Task, to record: TaskRecord) {
        record.id = task.id.rawValue
        record.title = task.title
        record.effortPoints = task.effort.points
        record.deadlineKindRaw = kindRaw(for: task.deadline.kind)
        record.deadlineDayKey = task.deadline.day.map(DayKey.key(for:))
        record.bucketID = task.bucketID.rawValue
        record.doneDayKey = doneDayKey(for: task.status)
        record.sprintStartDayKey = task.sprintMembership.map { DayKey.key(for: $0.sprintStart) }
        record.carriedCount = task.sprintMembership?.carriedCount ?? 0
        record.expiredDayKey = task.expiredOn.map(DayKey.key(for:))
        record.ignoredSprintOfferDayKeys = task.ignoredSprintOfferDays.map(DayKey.key(for:)).sorted()
        record.planningSkippedDayKeys = task.planningMemory.skipped.map(DayKey.key(for:)).sorted()
        record.planningAcceptedDayKeys = task.planningMemory.accepted.map(DayKey.key(for:)).sorted()
        record.createdAt = task.createdAt
    }

    /// Planning memory keys (PL TSD 4); a key that is not a real day is dropped.
    private static func days(from keys: [Int]) -> Set<CalendarDay> {
        Set(keys.compactMap { DayKey.day(from: $0) })
    }

    private static let logger = Logger(subsystem: "TodoSprint", category: "TaskRecordMapper")

    /// Someday never expires (EX AC-2): a stored key there is read as not expired, never a crash.
    private static func expiredOn(dayKey: Int?, deadline: Deadline) -> CalendarDay? {
        guard let dayKey else { return nil }
        guard deadline.kind != .someday, let day = DayKey.day(from: dayKey) else {
            logger.error("An expired day on a task could not be read and was ignored.")
            return nil
        }
        return day
    }

    private static func deadline(kindRaw: String, dayKey: Int?) -> Deadline? {
        switch kindRaw {
        case "someday":
            return .someday
        case "firm":
            return DayKey.day(from: dayKey).map(Deadline.firm)
        case "soft":
            return DayKey.day(from: dayKey).map(Deadline.soft)
        default:
            return nil
        }
    }

    private static func kindRaw(for kind: DeadlineKind) -> String {
        switch kind {
        case .firm: "firm"
        case .soft: "soft"
        case .someday: "someday"
        }
    }

    /// A done key that is not a real day reads as open, so the task stays visible (never a crash).
    private static func status(doneDayKey: Int?) -> TaskStatus {
        guard let day = DayKey.day(from: doneDayKey) else { return .open }
        return .done(on: day)
    }

    private static func doneDayKey(for status: TaskStatus) -> Int? {
        switch status {
        case .open: nil
        case .done(let day): DayKey.key(for: day)
        }
    }

    /// No start key, or one that is not a real day: in no sprint. A negative count reads as 0.
    private static func membership(sprintStartDayKey: Int?, carriedCount: Int) -> SprintMembership? {
        guard let start = DayKey.day(from: sprintStartDayKey) else { return nil }
        return SprintMembership(sprintStart: start, carriedCount: max(carriedCount, 0))
    }
}
