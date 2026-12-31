import Foundation

/// `ExtendSnapshot` + the S-11 selection -> `ExtendDisplay` (EX TSD 8.4; EX UX 5). Pure. Track B.
enum ExtendDisplayMapper {
    static let pickTodayOrLaterMessage = "Pick today or a later date."

    static func display(
        for snapshot: ExtendSnapshot,
        chosenDay: CalendarDay?,
        presentation: ExtendHost.Presentation,
        locale: Locale
    ) -> ExtendDisplay {
        let isSheet = presentation == .sheet
        let wasDue = DayFormatter.short(snapshot.expiredDeadlineDay, locale: locale)
        let wasDueSpoken = DayFormatter.long(snapshot.expiredDeadlineDay, locale: locale)
        return ExtendDisplay(
            title: "Extend deadline",
            taskLine: isSheet ? "\(snapshot.title) · was due \(wasDue)" : nil,
            taskLineAccessibilityLabel: isSheet ? "Extending \(snapshot.title), was due \(wasDueSpoken)." : nil,
            kindSegments: ["Firm", "Soft", "Someday"],
            plusOneDay: quickOption("+1 day", spokenSpan: "1 day", day: snapshot.quickDays.plusOneDay, locale: locale),
            plusOneWeek: quickOption("+1 week", spokenSpan: "1 week", day: snapshot.quickDays.plusOneWeek, locale: locale),
            chooseDateTitle: "Choose a date",
            calendarLowerBound: snapshot.earliestDay,
            saveTitle: chosenDay.map { "Save, \(DayFormatter.short($0, locale: locale))" } ?? "Save",
            isSaveEnabled: chosenDay != nil,
            footerText: "New dates count from today. \(pickTodayOrLaterMessage)",
            somedayButtonTitle: "Save as Someday",
            somedayFooterText: "The task goes back to \(snapshot.bucketName) with no deadline.",
            showsCancel: isSheet
        )
    }

    /// "+1 day" / "Thu 10 Jan" / "Extend by 1 day, to Thursday 10 January".
    private static func quickOption(_ title: String, spokenSpan: String, day: CalendarDay, locale: Locale) -> QuickOptionDisplay {
        QuickOptionDisplay(
            title: title,
            dateText: DayFormatter.short(day, locale: locale),
            accessibilityLabel: "Extend by \(spokenSpan), to \(DayFormatter.long(day, locale: locale))"
        )
    }

    /// The segment the sheet starts on (EX AC-27).
    static func selection(for kind: DatedDeadlineKind) -> ExtendKindSelection {
        kind == .firm ? .firm : .soft
    }

    /// The dated kind of a selection; nil for Someday.
    static func datedKind(_ selection: ExtendKindSelection) -> DatedDeadlineKind? {
        switch selection {
        case .firm: .firm
        case .soft: .soft
        case .someday: nil
        }
    }
}
