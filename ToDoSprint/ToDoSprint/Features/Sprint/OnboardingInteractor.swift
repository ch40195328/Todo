import Foundation

/// S-01. TSD SP 7.
@MainActor
protocol OnboardingInteractor {
    /// The current options (one per allowed length, last day if started today), then on a day change.
    func onboardingUpdates() -> AsyncStream<OnboardingSnapshot>
    /// Starts sprint 1 today with this length. Throws `PersistenceError`.
    func startFirstSprint(length: SprintLength) async throws -> Sprint
}
