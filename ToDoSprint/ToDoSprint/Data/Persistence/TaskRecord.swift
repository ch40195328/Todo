import Foundation
import SwiftData

/// One row per task; owned by `SwiftDataTaskManager`. TSD BT 3, iteration 1 subset: the done,
/// sprint, expiry, offer and planning fields are added later with defaults (a shared change).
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
    var createdAt: Date = Date.distantPast

    init() {}
}
