import Foundation

/// Maps `TaskRecord` <-> `Task` for `SwiftDataTaskManager` (TSD BT 3).
/// Day keys are yyyymmdd (`DayKey`); no `Date` is stored for deadlines.
enum TaskRecordMapper {
    /// Nil for a record that cannot map: unknown deadline kind, effort outside `Effort.allowedPoints`,
    /// a Firm or Soft deadline without a valid day key, or a missing bucket. The caller logs and skips it.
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
            createdAt: record.createdAt
        )
    }

    /// Writes every field of `task`; Someday stores no day key (AC-10).
    static func write(_ task: Task, to record: TaskRecord) {
        record.id = task.id.rawValue
        record.title = task.title
        record.effortPoints = task.effort.points
        record.deadlineKindRaw = kindRaw(for: task.deadline.kind)
        record.deadlineDayKey = task.deadline.day.map(DayKey.key(for:))
        record.bucketID = task.bucketID.rawValue
        record.createdAt = task.createdAt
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
}
