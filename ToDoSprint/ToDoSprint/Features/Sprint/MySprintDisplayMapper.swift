import Foundation

/// Domain -> display for S-02. Copy: SP UX 3.2 to 3.6.
/// Iteration 2 stub: still the iteration 0 output (header position line and the full-empty state);
/// Track 2 maps the sections, rows, effort line and the other empty states.
enum MySprintDisplayMapper {
    static func display(for snapshot: MySprintSnapshot, locale: Locale) -> MySprintDisplay {
        MySprintDisplay(
            header: header(for: snapshot.position, locale: locale),
            content: .fullEmpty(emptyState, showsAddExisting: false)
        )
    }

    /// "Day 5 of 14, last day Sat 12 Jan"; VoiceOver "Day 5 of 14, last day Saturday 12 January".
    static func header(for position: SprintPosition, locale: Locale) -> HeaderDisplay {
        let day = "Day \(position.dayNumber) of \(position.lengthInDays), last day"
        return HeaderDisplay(
            positionText: "\(day) \(DayFormatter.short(position.lastDay, locale: locale))",
            effortText: nil,
            accessibilityLabel: "\(day) \(DayFormatter.long(position.lastDay, locale: locale))"
        )
    }

    static let emptyState = EmptyStateDisplay(
        title: "Nothing in this sprint yet",
        message: "Add the tasks you're committing to for this sprint."
    )
}
