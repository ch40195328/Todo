import Foundation

/// Domain -> display for S-02 (iteration 0: header and full-empty state). Copy: SP UX 3.2, 3.6.
enum MySprintDisplayMapper {
    static func display(for snapshot: MySprintSnapshot) -> MySprintDisplay {
        MySprintDisplay(header: header(for: snapshot.position), emptyState: emptyState)
    }

    /// "Day 5 of 14, last day Sat 12 Jan"; VoiceOver "Day 5 of 14, last day Saturday 12 January".
    static func header(for position: SprintPosition) -> HeaderDisplay {
        let day = "Day \(position.dayNumber) of \(position.lengthInDays), last day"
        return HeaderDisplay(
            positionText: "\(day) \(DayFormatter.short(position.lastDay))",
            accessibilityLabel: "\(day) \(DayFormatter.long(position.lastDay))"
        )
    }

    static let emptyState = EmptyStateDisplay(
        title: "Nothing in this sprint yet",
        message: "Add the tasks you're committing to for this sprint."
    )
}
