import Foundation

/// S-03b display mapping and copy, both modes (PL TSD 8.2; PL UX 4.2 to 4.7, 9). Pure.
enum PlanningDisplayMapper {
    static func display(
        for snapshot: PlanningSnapshot,
        inFlight: Set<TaskID>,
        locale: Locale
    ) -> PlanningDisplay {
        let mode = snapshot.window.target.mode
        let isNext = mode == .planNextSprint
        let content = content(for: snapshot, inFlight: inFlight, locale: locale)
        let hasTasks = snapshot.hasAnyTask
        return PlanningDisplay(
            title: isNext ? "Plan next sprint" : "Plan this sprint",
            summary: hasTasks ? summary(for: snapshot, locale: locale) : nil,
            sectionHeader: isNext ? "Due in the next sprint" : "Due in this sprint",
            content: content,
            showsAddOtherTasks: hasTasks,
            pickerSlot: snapshot.window.slot
        )
    }

    /// "Next sprint: 6h" / "This sprint: 9h" / "Next sprint: 11h+".
    static func totalText(_ total: EffortTotal, mode: PlanningEntry) -> String {
        "\(sprintName(mode)): \(EffortTextFormatter.total(total))"
    }

    /// "Next sprint: 5 hours" / "This sprint: 11 plus hours".
    static func spokenTotal(_ total: EffortTotal, mode: PlanningEntry) -> String {
        "\(sprintName(mode)): \(EffortTextFormatter.spokenTotal(total))"
    }

    /// "Next sprint" / "This sprint".
    static func sprintName(_ mode: PlanningEntry) -> String {
        mode == .planNextSprint ? "Next sprint" : "This sprint"
    }

    // MARK: - Private

    /// In this order: no task, suggestions, handled, nothing due (PL TSD 8.2).
    private static func content(
        for snapshot: PlanningSnapshot,
        inFlight: Set<TaskID>,
        locale: Locale
    ) -> PlanningContentDisplay {
        let isNext = snapshot.window.target.mode == .planNextSprint
        if !snapshot.hasAnyTask {
            return .noTasks(message: "No tasks yet. Create tasks with + in My Sprint or My Buckets.")
        }
        if !snapshot.suggestions.isEmpty {
            return .suggestions(snapshot.suggestions.map {
                row(for: $0, isNext: isNext, isBusy: inFlight.contains($0.task.id), locale: locale)
            })
        }
        if snapshot.hasHandledSuggestions {
            return .allHandled(message: "All suggestions handled.", doneTitle: "Done")
        }
        return .nothingDue(message: isNext ? "Nothing is due in the next sprint." : "Nothing else is due in this sprint.")
    }

    /// "Sun 13 Jan – Sat 26 Jan" / "Today – Sat 26 Jan", with the total.
    private static func summary(for snapshot: PlanningSnapshot, locale: Locale) -> PlanningSummaryDisplay {
        let window = snapshot.window
        let mode = window.target.mode
        let isNext = mode == .planNextSprint
        let shortFirst = isNext ? DayFormatter.short(window.firstDay, locale: locale) : "Today"
        let longFirst = isNext ? DayFormatter.long(window.firstDay, locale: locale) : "Today"
        let shortLast = DayFormatter.short(window.lastDay, locale: locale)
        let longLast = DayFormatter.long(window.lastDay, locale: locale)
        return PlanningSummaryDisplay(
            rangeText: "\(shortFirst) – \(shortLast)",
            totalText: totalText(snapshot.total, mode: mode),
            accessibilityLabel: "\(longFirst) to \(longLast). \(spokenTotal(snapshot.total, mode: mode))."
        )
    }

    /// The shared picker row (no badge, no done button, no carried mark), with Add and Skip.
    private static func row(for placed: PlacedTask, isNext: Bool, isBusy: Bool, locale: Locale) -> SuggestionRowDisplay {
        let base = TaskRowDisplayMapper.display(
            for: placed,
            today: CalendarDay(dayNumber: 0),
            context: .picker,
            locale: locale
        )
        return SuggestionRowDisplay(
            id: base.id,
            title: base.title,
            metaText: base.metaText,
            firmLabel: base.firmLabel,
            accessibilityLabel: base.accessibilityLabel,
            addLabel: "Add, \(base.title)",
            skipLabel: "Skip, \(base.title)",
            addHint: isNext ? "Adds to the next sprint" : "Adds to this sprint",
            skipHint: "Not suggested again for this sprint",
            isBusy: isBusy
        )
    }
}
