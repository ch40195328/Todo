import Foundation
import SwiftData

/// One row per task; owned by `SwiftDataTaskManager`. TSD BT 3, with the planning fields (defaulted;
/// mapped by `TaskRecordMapper`, Track B).
/// Tasks reference buckets by value, not by relationship. CloudKit-compatible.
@Model
final class TaskRecord {
    var id: UUID = UUID()
    var title: String = ""
    var effortPoints: Int = 1
    /// "firm" | "soft" | "someday".
    var deadlineKindRaw: String = "someday"
    /// yyyymmdd (`DayKey`), nil for someday.
    var deadlineDayKey: Int? = nil
    var bucketID: UUID? = nil
    /// yyyymmdd; nil means open.
    var doneDayKey: Int? = nil
    /// yyyymmdd; nil means in no sprint (SP TSD 3). Writing nil also writes `carriedCount = 0`.
    var sprintStartDayKey: Int? = nil
    /// SC TSD; stored, not incremented before rollover.
    var carriedCount: Int = 0
    /// yyyymmdd of `Task.expiredOn` (EX TSD 3); nil means not expired. On a Someday task it maps to
    /// `expiredOn = nil` (logged, EX AC-2).
    var expiredDayKey: Int? = nil
    /// yyyymmdd keys of `Task.ignoredSprintOfferDays` (BT TSD 6.6).
    var ignoredSprintOfferDayKeys: [Int] = []
    /// yyyymmdd keys of `Task.planningMemory.skipped` (PL TSD 4, BT TSD 3).
    var planningSkippedDayKeys: [Int] = []
    /// yyyymmdd keys of `Task.planningMemory.accepted` (PL TSD 4, BT TSD 3).
    var planningAcceptedDayKeys: [Int] = []
    var createdAt: Date = Date.distantPast

    init() {}
}
