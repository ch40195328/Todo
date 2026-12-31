import Foundation

/// Domain -> display for S-02. Copy: SP UX 3.2 to 3.6. Pure. The sections are in
/// `MySprintDisplayMapper+Sections.swift`.
enum MySprintDisplayMapper {
    static func display(for snapshot: MySprintSnapshot, locale: Locale) -> MySprintDisplay {
        let isSprintEmpty = snapshot.thisSprintTasks.isEmpty && snapshot.doneTasks.isEmpty
        let header = header(
            for: snapshot.position,
            effort: isSprintEmpty ? nil : snapshot.effort,
            locale: locale
        )
        let card = snapshot.wrapUpCard.map(WrapUpCardDisplayMapper.display(for:))
        let planMenuTitle = planMenuTitle(for: snapshot.planningEntry)
        guard !(isSprintEmpty && snapshot.nextSprintTasks.isEmpty) else {
            let empty = snapshot.hasPullCandidates ? emptyStateWithOpenTasks : emptyState
            return MySprintDisplay(
                header: header,
                card: card,
                content: .fullEmpty(empty, showsAddExisting: snapshot.hasPullCandidates),
                planMenuTitle: planMenuTitle
            )
        }
        return MySprintDisplay(
            header: header,
            card: card,
            content: sections(for: snapshot, locale: locale),
            planMenuTitle: planMenuTitle
        )
    }

    /// The More menu entry: "Plan next sprint" | "Plan this sprint" (SP AC-60, PL AC-27, AC-38).
    static func planMenuTitle(for entry: PlanningEntry) -> String {
        switch entry {
        case .planNextSprint: "Plan next sprint"
        case .planThisSprint: "Plan this sprint"
        }
    }

    /// "Day 5 of 14, last day Sat 12 Jan"; VoiceOver "Day 5 of 14, last day Saturday 12 January".
    static func header(for position: SprintPosition, locale: Locale) -> HeaderDisplay {
        header(for: position, effort: nil, locale: locale)
    }

    /// With `effort`, the effort line "9 of 18h done" (AC-38) and the spoken
    /// "Day 5 of 14, last day Saturday 12 January. 9 of 18 hours done."
    static func header(for position: SprintPosition, effort: SprintEffortSummary?, locale: Locale) -> HeaderDisplay {
        let day = "Day \(position.dayNumber) of \(position.lengthInDays), last day"
        var spoken = "\(day) \(DayFormatter.long(position.lastDay, locale: locale))"
        if let effort {
            spoken += ". \(EffortTextFormatter.spokenSummary(effort))."
        }
        return HeaderDisplay(
            positionText: "\(day) \(DayFormatter.short(position.lastDay, locale: locale))",
            effortText: effort.map(EffortTextFormatter.summary),
            accessibilityLabel: spoken
        )
    }

    /// "Empty, no open tasks anywhere" (SP UX 3.6).
    static let emptyState = EmptyStateDisplay(
        title: "Nothing in this sprint yet",
        message: "Add the tasks you're committing to for this sprint."
    )

    /// "Empty, open tasks exist" (SP UX 3.6, AC-18).
    static let emptyStateWithOpenTasks = EmptyStateDisplay(
        title: "Nothing in this sprint yet",
        message: "Add the tasks you're committing to for this sprint. "
            + "Tasks you create in My Buckets join a sprint only when you add them."
    )
}
