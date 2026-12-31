import Foundation

/// The S-02 sections (SP UX 3.1, 3.3 to 3.6; TSD SP 8.3).
extension MySprintDisplayMapper {
    static let inlineEmptyText = "Nothing in this sprint yet."
    static let nextSprintFooterText = "You can mark these done once the next sprint starts."

    /// This sprint (rows, inline empty or all done), Next sprint (nil when empty, AC-33) and Done.
    static func sections(for snapshot: MySprintSnapshot, locale: Locale) -> MySprintContent {
        let thisSprint: ThisSprintDisplay
        if !snapshot.thisSprintTasks.isEmpty {
            thisSprint = .rows(rows(snapshot.thisSprintTasks, today: snapshot.today, locale: locale))
        } else if !snapshot.doneTasks.isEmpty {
            let start = DayFormatter.short(snapshot.nextSprint.start, locale: locale)
            thisSprint = .allDone(
                text: "Everything in this sprint is done. The next sprint starts \(start).",
                showsAddExisting: snapshot.hasPullCandidates
            )
        } else {
            thisSprint = .inlineEmpty(text: inlineEmptyText, showsAddExisting: snapshot.hasPullCandidates)
        }
        return .sections(
            thisSprint: thisSprint,
            nextSprint: nextSprintSection(for: snapshot, locale: locale),
            done: rows(snapshot.doneTasks, today: snapshot.today, locale: locale)
        )
    }

    /// "Next sprint · starts Sun 13 Jan · 6h"; VoiceOver "Next sprint, starts Sunday 13 January, 6 hours".
    static func nextSprintSection(for snapshot: MySprintSnapshot, locale: Locale) -> NextSprintSectionDisplay? {
        guard !snapshot.nextSprintTasks.isEmpty else { return nil }
        let start = snapshot.nextSprint.start
        let effort = snapshot.nextSprintEffort
        return NextSprintSectionDisplay(
            headerText: "Next sprint · starts \(DayFormatter.short(start, locale: locale)) · "
                + EffortTextFormatter.total(effort),
            headerAccessibilityLabel: "Next sprint, starts \(DayFormatter.long(start, locale: locale)), "
                + EffortTextFormatter.spokenTotal(effort),
            footerText: nextSprintFooterText,
            rows: rows(snapshot.nextSprintTasks, today: snapshot.today, locale: locale)
        )
    }

    /// Context `.mySprint`. This sprint and Next sprint rows: Send back and Delete; Done rows: Delete
    /// only (AC-65).
    static func rows(_ placed: [PlacedTask], today: CalendarDay, locale: Locale) -> [MySprintRowDisplay] {
        placed.map { placedTask in
            MySprintRowDisplay(
                row: SprintRowDisplayMapper.display(for: placedTask, today: today, context: .mySprint, locale: locale),
                actions: placedTask.placement == .doneInThisSprint ? [.delete] : [.sendBackToBucket, .delete]
            )
        }
    }
}
