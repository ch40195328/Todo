import Foundation
import SwiftData

/// The wrap-up card memory (SC TSD 4); owned by `SwiftDataSprintManager`. One row per device store,
/// absent until a card first exists. Kept apart from `SprintScheduleRecord` so card writes never conflict
/// with the schedule compare-and-set. CloudKit-compatible: defaulted fields, no unique attribute, no
/// relationship.
@Model
final class WrapUpCardRecord {
    /// yyyymmdd (`DayKey`); nil means no memory.
    var sprintStartDayKey: Int? = nil
    var isCompact: Bool = false

    init() {}
}
