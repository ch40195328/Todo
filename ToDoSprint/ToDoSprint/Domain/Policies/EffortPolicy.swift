import Foundation

/// 1 point is about 1 hour (PATTERNS 5, AC-8). Range and default are on `Effort`. TSD BT 6.3.
enum EffortPolicy {
    static func hours(for effort: Effort) -> Int {
        effort.points
    }

    /// True for `Effort.openEndedPoints` (shown "10h+").
    static func isOpenEnded(_ effort: Effort) -> Bool {
        effort.points >= Effort.openEndedPoints
    }
}
