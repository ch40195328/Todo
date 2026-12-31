import Foundation

/// The "Wrap up this sprint" card: whether it exists, full or compact, its title, its start step and the
/// memory to record (SC 3.1; AC-1, AC-14, AC-15, AC-33, AC-39, AC-41, AC-43, AC-44). Pure. SC TSD 7.4.
enum WrapUpCardPolicy {
    /// The table in SC TSD 7.4. A memory for another sprint is treated as none. Compact never returns to
    /// full for that sprint. Note the decision of 2026-12-28 (SC TSD 15): after a clock set back before the
    /// check day, the card stays visible in its current state until the sprint ends.
    static func evaluate(
        currentSprint: Sprint,
        today: CalendarDay,
        memory: WrapUpCardMemory?,
        unfinishedCount: Int,
        suggestionCount: Int
    ) -> WrapUpCardEvaluation {
        fatalError("Iteration 4 stub")
    }

    /// `unfinishedCount > 0` -> `.wrapUpThisSprint`; else `suggestionCount > 0` -> `.planNextSprint`;
    /// else `.wrapUpThisSprint` (AC-39).
    static func title(unfinishedCount: Int, suggestionCount: Int) -> WrapUpCardTitle {
        fatalError("Iteration 4 stub")
    }

    /// `unfinishedCount > 0` -> `.sprintCheck`; else `suggestionCount > 0` -> `.planning(.planNextSprint)`;
    /// else `.sprintCheck` ("Nothing left to decide.").
    static func startStep(unfinishedCount: Int, suggestionCount: Int) -> WrapUpStep {
        fatalError("Iteration 4 stub")
    }
}
