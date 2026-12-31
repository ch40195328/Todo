import Foundation

/// Whether a save raises "Add to this sprint?" (O-2). TSD BT 6.6.
enum SprintOfferDecision: Hashable, Sendable {
    case offer(deadlineDay: CalendarDay)
    case noOffer
}

/// BT 3.2 "Offer to add to the current sprint". Pure. TSD BT 6.6.
enum SprintOfferPolicy {
    /// Offers only when all hold: origin is not `.mySprint`; `currentSprint != nil`; `placement == .none`;
    /// `newDeadline.day` exists; `today <= day <= currentSprint.lastDay` (AC-39); the date changed
    /// (`previousDeadline?.day != newDeadline.day`); `day` is not in `ignoredDays` (AC-44). Else `.noOffer`.
    /// `previousDeadline` is nil for a new task; `origin` is nil for Extend (EX TSD 5.4 step 4) and edits.
    static func decide(
        previousDeadline: Deadline?,
        newDeadline: Deadline,
        placement: SprintPlacement,
        origin: TaskEditorOrigin?,
        currentSprint: Sprint?,
        today: CalendarDay,
        ignoredDays: Set<CalendarDay>
    ) -> SprintOfferDecision {
        guard origin != .mySprint,
              let currentSprint,
              placement == .none,
              let day = newDeadline.day,
              today <= day, day <= currentSprint.lastDay,
              previousDeadline?.day != day,
              !ignoredDays.contains(day)
        else { return .noOffer }
        return .offer(deadlineDay: day)
    }
}
