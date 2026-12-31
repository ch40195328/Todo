import Foundation

/// The planned sprint's total (PL 3.2; AC-25, AC-39, AC-46). Pure. PL TSD 6.4. Uses
/// `SprintEffortPolicy.total(of:)`; no limit, no warning.
enum PlanningTotalPolicy {
    /// `.planNextSprint`: tasks placed `.nextSprint` only (P-10). `.planThisSprint`: `.thisSprint` and
    /// `.doneInThisSprint`, done tasks included (AC-46).
    static func total(placed: [PlacedTask], mode: PlanningEntry) -> EffortTotal {
        let counted: Set<SprintPlacement> = switch mode {
        case .planNextSprint: [.nextSprint]
        case .planThisSprint: [.thisSprint, .doneInThisSprint]
        }
        return SprintEffortPolicy.total(of: placed.filter { counted.contains($0.placement) }.map(\.task))
    }
}
