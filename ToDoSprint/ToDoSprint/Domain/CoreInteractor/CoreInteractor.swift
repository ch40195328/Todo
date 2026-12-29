import Foundation

/// Holds every Manager and nothing else. Behavior lives in the per-feature extensions
/// (`CoreInteractor+<Feature>.swift`). Today is always `dayManager.today()`, passed into Policies.
/// Later iterations add their Managers here (a shared change). PATTERNS 2, 3.
@MainActor
final class CoreInteractor {
    let sprintManager: any SprintManager
    let dayManager: any DayManager

    init(sprintManager: any SprintManager, dayManager: any DayManager) {
        self.sprintManager = sprintManager
        self.dayManager = dayManager
    }
}
