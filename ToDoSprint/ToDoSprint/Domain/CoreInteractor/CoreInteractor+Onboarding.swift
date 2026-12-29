import Foundation

extension CoreInteractor: OnboardingInteractor {
    /// Iteration 0: today's options once. Re-emitting on a day change comes with `dayUpdates()`.
    func onboardingUpdates() -> AsyncStream<OnboardingSnapshot> {
        let today = dayManager.today()
        let snapshot = OnboardingSnapshot(
            today: today,
            options: SprintWindowPolicy.lengthOptions(today: today)
        )
        let (stream, continuation) = AsyncStream<OnboardingSnapshot>.makeStream()
        continuation.yield(snapshot)
        return stream
    }

    /// Sprint 1 starts on the day of the call (SP AC-2, AC-3). If a schedule already exists it is kept.
    func startFirstSprint(length: SprintLength) async throws -> Sprint {
        let schedule = SprintWindowPolicy.firstSchedule(today: dayManager.today(), length: length)
        let stored = try await sprintManager.startFirstSprint(schedule)
        return stored.currentSprint
    }
}
