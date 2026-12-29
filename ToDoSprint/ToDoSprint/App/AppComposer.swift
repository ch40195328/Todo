import Foundation

/// The composition root: builds Services, then Managers, then one CoreInteractor. PATTERNS 7.
/// No singletons, no static shared state. Tests and previews build their own graphs.
@MainActor
enum AppComposer {
    static func makeCoreInteractor(inMemory: Bool) -> CoreInteractor {
        let persistence = SwiftDataPersistenceService(inMemory: inMemory)
        let clock = SystemClockService()
        return CoreInteractor(
            sprintManager: SwiftDataSprintManager(persistence: persistence),
            dayManager: DefaultDayManager(clock: clock)
        )
    }
}
