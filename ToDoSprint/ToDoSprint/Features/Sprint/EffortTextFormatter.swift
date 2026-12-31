import Foundation

/// Effort totals as text (DS-4, SP TSD 8): "18h" / "12h+"; done part "9" / "10+"; VoiceOver
/// "12 plus hours". So "9 of 18h done", "10+ of 12h+ done", "Next sprint · starts Sun 13 Jan · 11h+". Pure.
enum EffortTextFormatter {
    /// "18h", "12h+".
    static func total(_ total: EffortTotal) -> String {
        fatalError("Iteration 2 stub")
    }

    /// The done part: "9", "10+".
    static func done(_ done: EffortTotal) -> String {
        fatalError("Iteration 2 stub")
    }

    /// "9 of 18h done".
    static func summary(_ summary: SprintEffortSummary) -> String {
        fatalError("Iteration 2 stub")
    }

    /// "9 of 18 hours done", "10 plus of 12 plus hours done".
    static func spokenSummary(_ summary: SprintEffortSummary) -> String {
        fatalError("Iteration 2 stub")
    }

    /// "6 hours", "11 plus hours".
    static func spokenTotal(_ total: EffortTotal) -> String {
        fatalError("Iteration 2 stub")
    }
}
