import Foundation

/// The card in My Sprint, the first row below the header (SC TSD 9.1; SP AC-51, AC-58, AC-59).
struct WrapUpCardDisplay: Hashable, Sendable {
    enum Style: Hashable, Sendable {
        case full
        case compact
    }

    let style: Style
    /// "Wrap up this sprint" | "Plan next sprint".
    let title: String
    /// "3 tasks to decide · 2 tasks due in the next sprint"; "2 tasks are due in the next sprint.";
    /// "Nothing left to decide".
    let detail: String
    /// "Wrap up this sprint, 3 tasks to decide, 2 tasks due in the next sprint".
    let accessibilityLabel: String
    /// "Opens the sprint check" | "Opens planning for the next sprint".
    let accessibilityHint: String
    /// True only for `.full`.
    let showsNotNow: Bool
    /// "Keeps this as a row at the top of My Sprint".
    let notNowHint: String
}
