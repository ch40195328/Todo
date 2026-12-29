import Foundation

extension CoreInteractor: MySprintInteractor {
    /// A snapshot for each stored schedule, positioned at today. Nothing is emitted while no schedule exists.
    /// Iteration 0: today is read when the schedule emits; midnight and foreground updates come later.
    func mySprintUpdates() -> AsyncStream<MySprintSnapshot> {
        let dayManager = self.dayManager
        return sprintManager.scheduleUpdates().compactMapDistinct { schedule in
            guard let schedule else { return nil }
            let today = dayManager.today()
            let sprint = schedule.currentSprint
            return MySprintSnapshot(
                today: today,
                sprint: sprint,
                position: SprintWindowPolicy.position(of: sprint, today: today)
            )
        }
    }
}
