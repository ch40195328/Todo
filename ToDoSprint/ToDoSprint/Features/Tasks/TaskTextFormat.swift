import Foundation

/// Effort and deadline wording shared by the task row and the task editor (AC-8, AC-26; BT UX 2, 6).
/// Formats from the entity; the rules themselves stay in `Effort` (PATTERNS 5).
enum TaskTextFormat {
    /// "2h"; "10h+" for `Effort.openEndedPoints`.
    static func effortShort(_ effort: Effort) -> String {
        effort.points >= Effort.openEndedPoints ? "\(effort.points)h+" : "\(effort.points)h"
    }

    /// "1 hour", "2 hours", "10 hours or more".
    static func effortSpoken(_ effort: Effort) -> String {
        if effort.points >= Effort.openEndedPoints {
            return "\(effort.points) hours or more"
        }
        return effort.points == 1 ? "1 hour" : "\(effort.points) hours"
    }

    /// "Firm", "Soft", "Someday".
    static func kindName(_ kind: DeadlineKind) -> String {
        switch kind {
        case .firm: "Firm"
        case .soft: "Soft"
        case .someday: "Someday"
        }
    }
}
