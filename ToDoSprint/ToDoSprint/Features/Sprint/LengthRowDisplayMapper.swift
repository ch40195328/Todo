import Foundation

/// Domain -> display for S-01 rows. Copy: APP-FLOW 2.1, SP UX 2.
enum LengthRowDisplayMapper {
    static func rows(options: [SprintLengthOption], selected: SprintLength) -> [LengthRowDisplay] {
        options.map { option in
            let weeks = weeksText(option.length)
            return LengthRowDisplay(
                length: option.length,
                title: "\(weeks) · last day \(DayFormatter.short(option.lastDay))",
                accessibilityLabel: "\(weeks), last day \(DayFormatter.long(option.lastDay))",
                isSelected: option.length == selected
            )
        }
    }

    /// "1 week", "2 weeks".
    static func weeksText(_ length: SprintLength) -> String {
        length.weeks == 1 ? "1 week" : "\(length.weeks) weeks"
    }
}
