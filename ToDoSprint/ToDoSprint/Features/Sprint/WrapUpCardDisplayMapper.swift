import Foundation

/// `WrapUpCard` -> `WrapUpCardDisplay` (SC TSD 9.1; PL UX 2.3, 2.7; APP-FLOW 4.3). Pure. Track A.
enum WrapUpCardDisplayMapper {
    /// Detail, accessibility label and hint by the rules of SC TSD 9.1.
    static func display(for card: WrapUpCard) -> WrapUpCardDisplay {
        let title = title(card.title)
        let parts = detailParts(unfinishedCount: card.unfinishedCount, suggestionCount: card.suggestionCount)
        return WrapUpCardDisplay(
            style: card.presentation == .full ? .full : .compact,
            title: title,
            detail: parts.joined(separator: " · "),
            accessibilityLabel: ([title] + parts).joined(separator: ", "),
            accessibilityHint: card.startStep == .sprintCheck ? opensCheckHint : opensPlanningHint,
            showsNotNow: card.presentation == .full,
            notNowHint: notNowHint
        )
    }

    static func title(_ title: WrapUpCardTitle) -> String {
        switch title {
        case .wrapUpThisSprint: "Wrap up this sprint"
        case .planNextSprint: "Plan next sprint"
        }
    }

    /// Wrap variant: the non-zero parts "3 tasks to decide", "2 tasks due in the next sprint". Plan
    /// variant: "2 tasks are due in the next sprint.". Nothing left: "Nothing left to decide".
    static func detailParts(unfinishedCount: Int, suggestionCount: Int) -> [String] {
        guard unfinishedCount > 0 else {
            guard suggestionCount > 0 else { return ["Nothing left to decide"] }
            return [suggestionCount == 1
                ? "1 task is due in the next sprint."
                : "\(suggestionCount) tasks are due in the next sprint."]
        }
        var parts = [unfinishedCount == 1 ? "1 task to decide" : "\(unfinishedCount) tasks to decide"]
        if suggestionCount > 0 {
            parts.append(suggestionCount == 1
                ? "1 task due in the next sprint"
                : "\(suggestionCount) tasks due in the next sprint")
        }
        return parts
    }

    static let opensCheckHint = "Opens the sprint check"
    static let opensPlanningHint = "Opens planning for the next sprint"
    static let notNowHint = "Keeps this as a row at the top of My Sprint"
    static let notNowTitle = "Not now"
}
