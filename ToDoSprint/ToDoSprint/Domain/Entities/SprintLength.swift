import Foundation

/// Whole weeks, 1 to 4 (DECISIONS 2026-12-28, SP 3.1). The limit lives on the entity.
struct SprintLength: Hashable, Comparable, Sendable {
    let weeks: Int

    static let allowedWeeks: ClosedRange<Int> = 1...4
    static let `default` = SprintLength(unchecked: 2)

    /// Nil outside `allowedWeeks`.
    init?(weeks: Int) {
        guard Self.allowedWeeks.contains(weeks) else { return nil }
        self.weeks = weeks
    }

    private init(unchecked weeks: Int) {
        self.weeks = weeks
    }

    var days: Int { weeks * 7 }

    static func < (lhs: SprintLength, rhs: SprintLength) -> Bool {
        lhs.weeks < rhs.weeks
    }
}
