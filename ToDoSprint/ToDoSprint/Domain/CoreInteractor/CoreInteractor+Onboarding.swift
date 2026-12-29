import Foundation

extension CoreInteractor: OnboardingInteractor {
    /// Today's options, then new options whenever the day changes (APP-FLOW S-01 "day change").
    func onboardingUpdates() -> AsyncStream<OnboardingSnapshot> {
        dayManager.dayUpdates().compactMapDistinct { today in
            OnboardingSnapshot(today: today, options: SprintWindowPolicy.lengthOptions(today: today))
        }
    }

    /// Sprint 1 starts on the day of the call (SP AC-2, AC-3). If a schedule already exists it is kept.
    func startFirstSprint(length: SprintLength) async throws -> Sprint {
        let schedule = SprintWindowPolicy.firstSchedule(today: dayManager.today(), length: length)
        let stored = try await sprintManager.startFirstSprint(schedule)
        return stored.currentSprint
    }
}
