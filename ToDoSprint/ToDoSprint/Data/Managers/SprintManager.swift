import Foundation

/// The sprint schedule store. Iteration 0 subset of TSD SP 4.3.
protocol SprintManager: Sendable {
    /// Nil until onboarding ends.
    func schedule() async throws -> SprintSchedule?
    /// The current value, then on every change; equal consecutive values dropped.
    func scheduleUpdates() -> AsyncStream<SprintSchedule?>
    /// Inserts only if none exists; otherwise returns the stored one. Throws `PersistenceError`.
    func startFirstSprint(_ schedule: SprintSchedule) async throws -> SprintSchedule
}

actor SwiftDataSprintManager: SprintManager {
    private let persistence: any PersistenceService

    init(persistence: any PersistenceService) {
        self.persistence = persistence
    }

    func schedule() async throws -> SprintSchedule? {
        fatalError("Iteration 0 stub")
    }

    nonisolated func scheduleUpdates() -> AsyncStream<SprintSchedule?> {
        fatalError("Iteration 0 stub")
    }

    func startFirstSprint(_ schedule: SprintSchedule) async throws -> SprintSchedule {
        fatalError("Iteration 0 stub")
    }
}
