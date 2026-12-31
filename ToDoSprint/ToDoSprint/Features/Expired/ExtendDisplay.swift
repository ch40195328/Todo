import Foundation

/// The S-11 deadline type segment (EX TSD 8.4). Starts at the expired task's kind.
enum ExtendKindSelection: Hashable, Sendable {
    case firm
    case soft
    case someday
}

/// One quick option: "+1 day" / "Thu 10 Jan" / "Extend by 1 day, to Thursday 10 January". EX TSD 8.4.
struct QuickOptionDisplay: Hashable, Sendable {
    let title: String
    let dateText: String
    let accessibilityLabel: String
}

/// What S-11 shows. Deliberately no suggested date (EX AC-25). EX TSD 8.4.
struct ExtendDisplay: Hashable, Sendable {
    /// "Extend deadline".
    let title: String
    /// DX-2: "Submit expenses · was due Mon 7 Jan"; nil when `.pushed`.
    let taskLine: String?
    /// "Extending Submit expenses, was due Monday 7 January."
    let taskLineAccessibilityLabel: String?
    /// "Firm", "Soft", "Someday".
    let kindSegments: [String]
    /// "+1 day" / "Thu 10 Jan".
    let plusOneDay: QuickOptionDisplay
    /// "+1 week" / "Wed 16 Jan".
    let plusOneWeek: QuickOptionDisplay
    /// "Choose a date".
    let chooseDateTitle: String
    /// `earliestDay`; no upper bound.
    let calendarLowerBound: CalendarDay
    /// "Save" | "Save, Fri 18 Jan".
    let saveTitle: String
    /// `chosenDay != nil`.
    let isSaveEnabled: Bool
    /// "New dates count from today. Pick today or a later date."
    let footerText: String
    /// "Save as Someday" (VoiceOver "Save with no deadline").
    let somedayButtonTitle: String
    /// "The task goes back to Work with no deadline."
    let somedayFooterText: String
    /// `.sheet` only.
    let showsCancel: Bool
}
