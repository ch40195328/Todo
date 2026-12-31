import Foundation
import XCTest
@testable import ToDoSprint

/// Developer checks for the compare-and-set writes (SP TSD 4.3, 4.4, 9.3), in memory.
final class CompareAndSetDevTests: XCTestCase {
    func test_replaceSchedule_writesOnlyWhenExpectedMatches() async throws {
        let manager = SwiftDataSprintManager(persistence: SwiftDataPersistenceService(inMemory: true))
        let first = try await manager.startFirstSprint(Fixtures.firstScheduleTwoWeeks())
        let advanced = SprintWindowPolicy.advance(first, today: Fixtures.sprintTwoStart)

        let won = try await manager.replaceSchedule(expected: first, with: advanced)
        let lost = try await manager.replaceSchedule(expected: first, with: first)
        let stored = try await manager.schedule()

        XCTAssertTrue(won)
        XCTAssertFalse(lost)
        XCTAssertEqual(stored, advanced)
    }

    func test_replaceIfUnchanged_skipsEditedAndMissingTasks() async throws {
        let manager = SwiftDataTaskManager(persistence: SwiftDataPersistenceService(inMemory: true))
        let kept = task("Kept")
        let edited = task("Edited")
        try await manager.insert(kept)
        try await manager.insert(edited)
        var userEdit = edited
        userEdit.title = "Edited by the user"
        try await manager.update(userEdit)

        var keptCarried = kept
        keptCarried.sprintMembership = SprintMembership(sprintStart: Fixtures.sprintTwoStart, carriedCount: 1)
        var editedCarried = edited
        editedCarried.sprintMembership = keptCarried.sprintMembership
        let missing = task("Missing")
        let skipped = try await manager.replaceIfUnchanged([
            TaskReplacement(expected: kept, updated: keptCarried),
            TaskReplacement(expected: edited, updated: editedCarried),
            TaskReplacement(expected: missing, updated: missing),
        ])

        XCTAssertEqual(skipped, [edited.id, missing.id])
        let storedKept = try await manager.task(kept.id)
        let storedEdited = try await manager.task(edited.id)
        XCTAssertEqual(storedKept, keptCarried)
        XCTAssertEqual(storedEdited, userEdit)
    }

    private func task(_ title: String) -> Task {
        Task(id: TaskID(rawValue: UUID()), title: title, effort: Effort(points: 2)!, deadline: .someday,
             bucketID: BucketID(rawValue: UUID()),
             sprintMembership: SprintMembership(sprintStart: Fixtures.sprintOneStart, carriedCount: 0),
             createdAt: Date(timeIntervalSince1970: 0))
    }
}
