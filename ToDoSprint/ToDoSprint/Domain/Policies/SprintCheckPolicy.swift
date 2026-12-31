import Foundation

/// What counts as undecided in S-03a (SC 3.2; AC-3, AC-31). Pure. SC TSD 7.2.
/// The order (AC-32) is applied by CoreInteractor with `TaskOrderingPolicy.deadlineOrderFirmFirst`.
enum SprintCheckPolicy {
    /// `placement == .thisSprint && task.status == .open && task.expiredOn == nil`.
    static func isUndecided(_ task: Task, placement: SprintPlacement) -> Bool {
        placement == .thisSprint && task.status == .open && task.expiredOn == nil
    }

    /// Only undecided tasks: never done, Next sprint, no-sprint or expired ones. Input order kept.
    static func undecided(_ placed: [PlacedTask]) -> [PlacedTask] {
        placed.filter { isUndecided($0.task, placement: $0.placement) }
    }
}
