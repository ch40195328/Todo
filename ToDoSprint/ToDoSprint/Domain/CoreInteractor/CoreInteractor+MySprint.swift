import Foundation

extension CoreInteractor: MySprintInteractor {
    /// A snapshot for each stored schedule, positioned at today; the header follows a day change with
    /// no write (SP TSD 5.3, AC-41 header part, AC-55). Nothing is emitted while no schedule exists.
    func mySprintUpdates() -> AsyncStream<MySprintSnapshot> {
        Self.mergeLatest(sprintManager.scheduleUpdates(), dayManager.dayUpdates()).compactMapDistinct { pair in
            let (schedule, today) = pair
            guard let schedule else { return nil }
            let sprint = schedule.currentSprint
            return MySprintSnapshot(
                today: today,
                sprint: sprint,
                position: SprintWindowPolicy.position(of: sprint, today: today)
            )
        }
    }
}
