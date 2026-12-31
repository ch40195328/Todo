import Foundation

/// S-03a populated; the View shows the bottom toolbar only in this state (SC-D2). SC TSD 9.3.
struct SprintCheckDisplay: Hashable, Sendable {
    /// "Wrap up this sprint".
    let title: String
    /// "Choose what happens to each unfinished task. Carry moves it to the next sprint now. Anything you
    /// leave is carried when this sprint ends."
    let headerText: String
    /// "Done tasks need no decision."
    let footerText: String
    let rows: [SprintCheckRowDisplay]
    /// "Next: plan next sprint" (bottom toolbar, always enabled).
    let nextButtonTitle: String
    /// "Undecided tasks stay in this sprint."
    let nextButtonHint: String
}

/// One S-03a row. SC TSD 9.3.
struct SprintCheckRowDisplay: Identifiable, Hashable, Sendable {
    let id: TaskID
    /// Never truncated.
    let title: String
    /// "2h · Firm · Due Sat 12 Jan · Work"; "1h · Someday · Home · Carried once" (AC-4).
    let metaText: String
    /// "Firm" or nil.
    let firmLabel: String?
    /// "Call bank. 2 hours, Firm, due Saturday 12 January. Work." (+ " Carried once.")
    let accessibilityLabel: String
    /// Always the three, in `SprintCheckChoice.allCases` order.
    let choices: [SprintCheckChoiceDisplay]
    /// `id` is in `inFlight`.
    let isBusy: Bool
}

/// Text only (SC-D1): no symbol, style or emphasis field. SC TSD 9.3.
struct SprintCheckChoiceDisplay: Hashable, Sendable {
    let choice: SprintCheckChoice
    /// "Done" | "Carry to next sprint" | "Send back to bucket".
    let title: String
    /// "Done, Call bank".
    let accessibilityLabel: String
    /// "Moves it to Done in this sprint." | "Moves it to the next sprint now." |
    /// "Takes it out of the sprint. It stays in Work."
    let accessibilityHint: String
}

/// "Nothing left to decide."; no bottom toolbar (SC-D2). SC TSD 9.3.
struct SprintCheckCompleteDisplay: Hashable, Sendable {
    /// "Nothing left to decide."
    let title: String
    /// "Plan next sprint" (in-content borderless button).
    let planButtonTitle: String
    /// "Opens planning for the next sprint".
    let planButtonHint: String
}
