import Foundation
import SwiftData

/// One row; owned by `SwiftDataSprintManager`; absent until onboarding ends (SP AC-4).
/// CloudKit-compatible: defaulted or optional properties, no unique attribute, no relationships.
@Model
final class SprintScheduleRecord {
    /// yyyymmdd day keys.
    var firstSprintStartDayKey: Int? = nil
    var currentSprintStartDayKey: Int? = nil
    var currentLengthWeeks: Int = 2
    var nextLengthWeeks: Int = 2
    var previousSprintStartDayKey: Int? = nil
    var evaluatedThroughDayKey: Int? = nil

    init() {}
}
