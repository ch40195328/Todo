import Foundation

/// The "Wrap up this sprint" card: whether it exists, full or compact, its title, its start step and the
/// memory to record (SC 3.1; AC-1, AC-14, AC-15, AC-33, AC-39, AC-41, AC-43, AC-44). Pure. SC TSD 7.4.
enum WrapUpCardPolicy {
    /// The table in SC TSD 7.4. A memory for another sprint is treated as none. Compact never returns to
    /// full for that sprint. Decision of 2026-12-28 (SC TSD 15): after a clock set back before the check
    /// day, a card that exists for this sprint stays visible in its current state until the sprint ends,
    /// and nothing is recorded. Before the check day with no card, and after the last day, there is none.
    static func evaluate(
        currentSprint: Sprint,
        today: CalendarDay,
        memory: WrapUpCardMemory?,
        unfinishedCount: Int,
        suggestionCount: Int
    ) -> WrapUpCardEvaluation {
        let current = memory?.sprintStart == currentSprint.start ? memory : nil
        let card = { (presentation: WrapUpCardPresentation) in
            makeCard(currentSprint, presentation, unfinishedCount: unfinishedCount, suggestionCount: suggestionCount)
        }
        guard today <= currentSprint.lastDay else { return WrapUpCardEvaluation(card: nil, memoryToRecord: nil) }
        guard NinetyPercentPolicy.isInCheckPeriod(currentSprint, today: today) else {
            // Clock set back: an existing card keeps its state; nothing is recorded.
            guard let current else { return WrapUpCardEvaluation(card: nil, memoryToRecord: nil) }
            return WrapUpCardEvaluation(card: card(current.isCompact ? .compact : .full), memoryToRecord: nil)
        }
        let something = unfinishedCount > 0 || suggestionCount > 0
        switch (current, something) {
        case (nil, true):
            let record = WrapUpCardMemory(sprintStart: currentSprint.start, isCompact: false)
            return WrapUpCardEvaluation(card: card(.full), memoryToRecord: record)
        case (nil, false):
            return WrapUpCardEvaluation(card: nil, memoryToRecord: nil)
        case (let stored?, _) where stored.isCompact:
            return WrapUpCardEvaluation(card: card(.compact), memoryToRecord: nil)
        case (_?, true):
            return WrapUpCardEvaluation(card: card(.full), memoryToRecord: nil)
        case (_?, false):
            let record = WrapUpCardMemory(sprintStart: currentSprint.start, isCompact: true)
            return WrapUpCardEvaluation(card: card(.compact), memoryToRecord: record)
        }
    }

    /// `unfinishedCount > 0` -> `.wrapUpThisSprint`; else `suggestionCount > 0` -> `.planNextSprint`;
    /// else `.wrapUpThisSprint` (AC-39).
    static func title(unfinishedCount: Int, suggestionCount: Int) -> WrapUpCardTitle {
        unfinishedCount == 0 && suggestionCount > 0 ? .planNextSprint : .wrapUpThisSprint
    }

    /// `unfinishedCount > 0` -> `.sprintCheck`; else `suggestionCount > 0` -> `.planning(.planNextSprint)`;
    /// else `.sprintCheck` ("Nothing left to decide.").
    static func startStep(unfinishedCount: Int, suggestionCount: Int) -> WrapUpStep {
        unfinishedCount == 0 && suggestionCount > 0 ? .planning(.planNextSprint) : .sprintCheck
    }

    private static func makeCard(
        _ sprint: Sprint,
        _ presentation: WrapUpCardPresentation,
        unfinishedCount: Int,
        suggestionCount: Int
    ) -> WrapUpCard {
        WrapUpCard(
            sprintStart: sprint.start,
            title: title(unfinishedCount: unfinishedCount, suggestionCount: suggestionCount),
            presentation: presentation,
            unfinishedCount: unfinishedCount,
            suggestionCount: suggestionCount,
            startStep: startStep(unfinishedCount: unfinishedCount, suggestionCount: suggestionCount)
        )
    }
}
