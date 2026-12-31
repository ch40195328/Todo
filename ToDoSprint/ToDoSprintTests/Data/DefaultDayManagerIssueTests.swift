import Foundation
import XCTest
@testable import ToDoSprint

/// DefaultDayManager's in-memory day-evaluation issue (SP TSD 4.2; EX TSD 4): `setEvaluationIssue` and
/// `evaluationIssueUpdates()` (current value, then on change, equal consecutive values dropped).
/// FakeDayClockService and FakeTimeChangeService; never the real clock.
@MainActor
final class DefaultDayManagerIssueTests: XCTestCase {

    private func makeManager() -> DefaultDayManager {
        DefaultDayManager(clock: FakeDayClockService(now: Fixtures.utc(2030, 1, 13, 9), calendar: Fixtures.gregorian(timeZone: "UTC")),
                          timeChangeService: FakeTimeChangeService())
    }

    func test_SP_AC36_issueStream_startsNil() async {
        // Given a new DayManager; When subscribing; Then the first value is nil (no issue).
        let manager = makeManager()
        let recorder = StreamRecorder(manager.evaluationIssueUpdates())
        defer { recorder.cancel() }

        let values = await recorder.waitForValues(2, timeout: .milliseconds(300))

        XCTAssertEqual(values, [nil])
    }

    func test_SP_AC36_setIssue_thenClear_emitsEach_dropsRepeats() async {
        // Given a subscriber; When the issue is set twice to .tasksNotUpdated, then cleared;
        // Then the stream emits nil, .tasksNotUpdated, nil (the repeat is dropped).
        let manager = makeManager()
        let recorder = StreamRecorder(manager.evaluationIssueUpdates())
        defer { recorder.cancel() }
        _ = await recorder.waitForValues(1)

        await manager.setEvaluationIssue(.tasksNotUpdated)
        _ = await recorder.waitForValues(2)
        await manager.setEvaluationIssue(.tasksNotUpdated)
        await manager.setEvaluationIssue(nil)
        let values = await recorder.waitForValues(4, timeout: .milliseconds(300))

        XCTAssertEqual(values, [nil, .tasksNotUpdated, nil])
    }

    func test_SP_AC36_lateSubscriber_getsCurrentIssue() async {
        // Given the issue was set before anyone subscribed; When a subscriber arrives;
        // Then its first value is .tasksNotUpdated (the root alert shows even if it subscribes later).
        let manager = makeManager()
        await manager.setEvaluationIssue(.tasksNotUpdated)

        let recorder = StreamRecorder(manager.evaluationIssueUpdates())
        defer { recorder.cancel() }
        let values = await recorder.waitForValues(1)

        XCTAssertEqual(values.first, .tasksNotUpdated)
    }

    func test_SP_AC36_twoSubscribers_bothReceive() async {
        // Given two subscribers; When the issue is set; Then both receive .tasksNotUpdated.
        let manager = makeManager()
        let first = StreamRecorder(manager.evaluationIssueUpdates())
        let second = StreamRecorder(manager.evaluationIssueUpdates())
        defer {
            first.cancel()
            second.cancel()
        }
        _ = await first.waitForValues(1)
        _ = await second.waitForValues(1)

        await manager.setEvaluationIssue(.tasksNotUpdated)

        let firstValues = await first.waitForValues(2)
        let secondValues = await second.waitForValues(2)
        XCTAssertEqual(firstValues, [nil, .tasksNotUpdated])
        XCTAssertEqual(secondValues, [nil, .tasksNotUpdated])
    }

    func test_SP_AC36_settingIssue_doesNotEmitADay() async {
        // Given a subscriber to dayUpdates(); When the issue is set; Then no new day is emitted (only today, once).
        let manager = makeManager()
        let days = StreamRecorder(manager.dayUpdates())
        defer { days.cancel() }
        _ = await days.waitForValues(1)

        await manager.setEvaluationIssue(.tasksNotUpdated)
        let values = await days.waitForValues(2, timeout: .milliseconds(300))

        XCTAssertEqual(values, [Fixtures.day(2030, 1, 13)])
    }
}
