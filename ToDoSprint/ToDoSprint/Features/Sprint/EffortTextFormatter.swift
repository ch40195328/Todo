import Foundation

/// Effort totals as text (DS-4, SP TSD 8): "18h" / "12h+"; done part "9" / "10+"; VoiceOver
/// "12 plus hours". So "9 of 18h done", "10+ of 12h+ done", "Next sprint · starts Sun 13 Jan · 11h+". Pure.
enum EffortTextFormatter {
    /// "18h", "12h+".
    static func total(_ total: EffortTotal) -> String {
        "\(total.hours)h\(total.includesOpenEnded ? "+" : "")"
    }

    /// The done part: "9", "10+".
    static func done(_ done: EffortTotal) -> String {
        "\(done.hours)\(done.includesOpenEnded ? "+" : "")"
    }

    /// "9 of 18h done".
    static func summary(_ summary: SprintEffortSummary) -> String {
        "\(done(summary.done)) of \(total(summary.total)) done"
    }

    /// "9 of 18 hours done", "10 plus of 12 plus hours done".
    static func spokenSummary(_ summary: SprintEffortSummary) -> String {
        let donePart = "\(summary.done.hours)\(summary.done.includesOpenEnded ? " plus" : "")"
        return "\(donePart) of \(spokenTotal(summary.total)) done"
    }

    /// "6 hours", "11 plus hours", "1 hour".
    static func spokenTotal(_ total: EffortTotal) -> String {
        if total.includesOpenEnded {
            return "\(total.hours) plus hours"
        }
        return total.hours == 1 ? "1 hour" : "\(total.hours) hours"
    }
}
