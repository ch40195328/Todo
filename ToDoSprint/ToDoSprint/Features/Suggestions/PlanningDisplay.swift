import Foundation

/// S-03b content. PL TSD 8.2.
struct PlanningDisplay: Hashable, Sendable {
    /// "Plan next sprint" | "Plan this sprint".
    let title: String
    /// Nil in `.noTasks`.
    let summary: PlanningSummaryDisplay?
    /// "Due in the next sprint" | "Due in this sprint".
    let sectionHeader: String
    let content: PlanningContentDisplay
    /// The bottom toolbar "Add other tasks" (PL-D2); false only in `.noTasks`.
    let showsAddOtherTasks: Bool
    /// `window.slot`: the picker's fixed slot.
    let pickerSlot: SprintSlot
}

/// List content that scrolls away (PL-D3). PL TSD 8.2.
struct PlanningSummaryDisplay: Hashable, Sendable {
    /// "Sun 13 Jan – Sat 26 Jan" | "Today – Sat 26 Jan".
    let rangeText: String
    /// "Next sprint: 6h" | "This sprint: 9h" | "Next sprint: 11h+" | "…: 0h".
    let totalText: String
    /// "Sunday 13 January to Saturday 26 January. Next sprint: 11 plus hours."
    let accessibilityLabel: String
}

/// In this order: no task -> `.noTasks`; suggestions -> `.suggestions`; handled -> `.allHandled`;
/// else `.nothingDue`. PL TSD 8.2.
enum PlanningContentDisplay: Hashable, Sendable {
    case suggestions([SuggestionRowDisplay])
    /// "Nothing is due in the next sprint." | "Nothing else is due in this sprint."
    case nothingDue(message: String)
    /// "All suggestions handled.", "Done".
    case allHandled(message: String, doneTitle: String)
    /// "No tasks yet. Create tasks with + in My Sprint or My Buckets."
    case noTasks(message: String)
}

/// One suggestion with Add and Skip as equal text buttons. PL TSD 8.2.
struct SuggestionRowDisplay: Identifiable, Hashable, Sendable {
    let id: TaskID
    /// Never truncated.
    let title: String
    /// "4h · Firm · Due Wed 16 Jan · Work" (AC-5).
    let metaText: String
    /// "Firm" or nil.
    let firmLabel: String?
    /// "Tax return. 4 hours, Firm, due Wednesday 16 January. Work."
    let accessibilityLabel: String
    /// "Add, Tax return".
    let addLabel: String
    /// "Skip, Tax return".
    let skipLabel: String
    /// "Adds to the next sprint" | "Adds to this sprint".
    let addHint: String
    /// "Not suggested again for this sprint".
    let skipHint: String
    /// `id` is in `inFlight`.
    let isBusy: Bool
}
