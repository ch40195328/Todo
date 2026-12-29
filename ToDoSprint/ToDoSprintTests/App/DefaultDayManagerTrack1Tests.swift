import Foundation
import XCTest
@testable import ToDoSprint

/// DefaultDayManager, iteration 1 (SP TSD 4.2): `dayUpdates()` and its three triggers, with
/// FakeDayClockService (manual time, controllable sleeps) and FakeTimeChangeService. Never the real clock.
@MainActor
final class DefaultDayManagerTrack1Tests: XCTestCase {

    private var recorders: [Track1StreamRecorder<CalendarDay>] = []

    override func tearDown() async throws {
        for recorder in recorders { recorder.cancel() }
        recorders = []
        try await super.tearDown()
    }

    private struct Rig {
        let clock: FakeDayClockService
        let timeChanges: FakeTimeChangeService
        let manager: DefaultDayManager
    }

    /// Thu 3 Jan 2030 at `hour`:`minute` in `timeZone`.
    private func makeRig(now: Date = Track1.utc(2030, 1, 3, 23, 0), timeZone: String = "UTC") -> Rig {
        let clock = FakeDayClockService(now: now, calendar: Track1.gregorian(timeZone: timeZone))
        let timeChanges = FakeTimeChangeService()
        let manager = DefaultDayManager(clock: clock, timeChangeService: timeChanges)
        return Rig(clock: clock, timeChanges: timeChanges, manager: manager)
    }

    private func record(_ rig: Rig) -> Track1StreamRecorder<CalendarDay> {
        let recorder = Track1StreamRecorder(rig.manager.dayUpdates())
        recorders.append(recorder)
        return recorder
    }

    /// Subscribes and waits for the first value, the midnight sleep and the time-change subscription.
    private func subscribed(_ rig: Rig) async -> Track1StreamRecorder<CalendarDay> {
        let recorder = record(rig)
        _ = await recorder.waitForValues(1)
        let armed = await track1WaitUntil { rig.clock.pendingSleepCount >= 1 }
        XCTAssertTrue(armed, "no midnight sleep was armed")
        let listening = await track1WaitUntil { rig.timeChanges.subscriberCount >= 1 }
        XCTAssertTrue(listening, "TimeChangeService is not observed")
        return recorder
    }

    private nonisolated static func seconds(_ duration: Duration) -> Double {
        let parts = duration.components
        return Double(parts.seconds) + Double(parts.attoseconds) / 1e18
    }

    /// Waits a short while and returns everything recorded, for "nothing more was emitted" checks.
    private func settled(_ recorder: Track1StreamRecorder<CalendarDay>, beyond count: Int) async -> [CalendarDay] {
        await recorder.waitForValues(count + 1, timeout: .milliseconds(300))
    }

    // MARK: Current value (SP AC-41 header part: the app reads today on open)

    func test_SP_AC41_dayUpdates_emitsTodayFirst() async {
        // Given the clock reads Thu 3 Jan 2030 23:00 UTC; When subscribing;
        let rig = makeRig()
        let recorder = record(rig)

        // Then the first value is Thu 3 Jan 2030, and nothing else while time stands still.
        let values = await settled(recorder, beyond: 1)
        XCTAssertEqual(values, [Track1.day(2030, 1, 3)])
    }

    func test_SP_AC41_dayUpdates_todayInTheClocksTimeZone() async {
        // Given 3 Jan 2030 23:00 UTC is already Fri 4 Jan in Auckland; When subscribing there;
        let rig = makeRig(timeZone: "Pacific/Auckland")
        let recorder = record(rig)

        // Then the first value is Fri 4 Jan 2030.
        let values = await recorder.waitForValues(1)
        XCTAssertEqual(values.first, Track1.day(2030, 1, 4))
    }

    func test_dayUpdates_twoSubscribers_eachGetTheCurrentDayAndTheChange() async {
        // Given two screens subscribe;
        let rig = makeRig()
        let first = await subscribed(rig)
        let second = record(rig)
        _ = await second.waitForValues(1)

        // When the day changes (foreground on Fri 4 Jan);
        rig.clock.setNow(Track1.utc(2030, 1, 4, 8, 0))
        await rig.manager.appDidBecomeActive()

        // Then both get Thu 3 Jan, then Fri 4 Jan.
        let expected = [Track1.day(2030, 1, 3), Track1.day(2030, 1, 4)]
        let firstValues = await first.waitForValues(2)
        let secondValues = await second.waitForValues(2)
        XCTAssertEqual(firstValues, expected)
        XCTAssertEqual(secondValues, expected)
    }

    // MARK: Midnight (SP AC-55)

    func test_SP_AC55_midnightSleep_isUntilNextLocalMidnightPlusOneSecond() async {
        // Given it is Thu 3 Jan 2030 23:00:00 UTC; When subscribing;
        let rig = makeRig()
        _ = await subscribed(rig)

        // Then the manager sleeps 1 hour and 1 second (to Fri 4 Jan 00:00:01).
        let first = rig.clock.requestedSleeps.first
        XCTAssertEqual(first.map(Self.seconds) ?? -1, 3601, accuracy: 0.5)
    }

    func test_SP_AC55_midnightSleep_usesLocalMidnight_notUTC() async {
        // Given it is 3 Jan 2030 23:00 UTC = Fri 4 Jan 12:00 in Auckland (UTC+13 in January);
        let rig = makeRig(timeZone: "Pacific/Auckland")
        _ = await subscribed(rig)

        // Then the sleep ends at Auckland midnight plus one second: 12 hours and 1 second.
        let first = rig.clock.requestedSleeps.first
        XCTAssertEqual(first.map(Self.seconds) ?? -1, 12 * 3600 + 1, accuracy: 0.5)
    }

    func test_SP_AC55_midnightPasses_emitsTheNewDay() async {
        // Given the app is open on Thu 3 Jan at 23:00 UTC;
        let rig = makeRig()
        let recorder = await subscribed(rig)

        // When local midnight passes (the sleep ends at Fri 4 Jan 00:00:01);
        rig.clock.setNow(Track1.utc(2030, 1, 4, 0, 0, 1))
        rig.clock.fireSleeps()

        // Then Fri 4 Jan is emitted, without any foreground or time-change event.
        let values = await recorder.waitForValues(2)
        XCTAssertEqual(values, [Track1.day(2030, 1, 3), Track1.day(2030, 1, 4)])
    }

    func test_SP_AC55_afterMidnight_sleepIsReArmed_forTheNextMidnight() async {
        // Given midnight passed and Fri 4 Jan was emitted;
        let rig = makeRig()
        let recorder = await subscribed(rig)
        rig.clock.setNow(Track1.utc(2030, 1, 4, 0, 0, 1))
        rig.clock.fireSleeps()
        _ = await recorder.waitForValues(2)

        // Then a new sleep is armed, to Sat 5 Jan 00:00:01 (24 hours);
        let rearmed = await track1WaitUntil { rig.clock.requestedSleeps.count >= 2 && rig.clock.pendingSleepCount >= 1 }
        XCTAssertTrue(rearmed, "the midnight sleep was not re-armed")
        let second = rig.clock.requestedSleeps.dropFirst().first
        XCTAssertEqual(second.map(Self.seconds) ?? -1, 24 * 3600, accuracy: 0.5)

        // When the next midnight passes; Then Sat 5 Jan is emitted too.
        rig.clock.setNow(Track1.utc(2030, 1, 5, 0, 0, 1))
        rig.clock.fireSleeps()
        let values = await recorder.waitForValues(3)
        XCTAssertEqual(values, [Track1.day(2030, 1, 3), Track1.day(2030, 1, 4), Track1.day(2030, 1, 5)])
    }

    func test_SP_AC55_sleepEndsEarly_sameDay_noEmission_reArms() async {
        // Given the app is open on Thu 3 Jan at 23:00 UTC;
        let rig = makeRig()
        let recorder = await subscribed(rig)

        // When the sleep ends while it is still Thu 3 Jan (23:30);
        rig.clock.setNow(Track1.utc(2030, 1, 3, 23, 30))
        rig.clock.fireSleeps()

        // Then nothing is emitted and a new sleep is armed (30 minutes and 1 second).
        let values = await settled(recorder, beyond: 1)
        XCTAssertEqual(values, [Track1.day(2030, 1, 3)])
        let rearmed = await track1WaitUntil { rig.clock.requestedSleeps.count >= 2 && rig.clock.pendingSleepCount >= 1 }
        XCTAssertTrue(rearmed, "the midnight sleep was not re-armed")
        let second = rig.clock.requestedSleeps.dropFirst().first
        XCTAssertEqual(second.map(Self.seconds) ?? -1, 30 * 60 + 1, accuracy: 0.5)
    }

    // MARK: Foreground (SP AC-54)

    func test_SP_AC54_appDidBecomeActive_afterMidnight_emitsTheNewDay() async {
        // Given the app went to the background on Thu 3 Jan;
        let rig = makeRig()
        let recorder = await subscribed(rig)

        // When it returns on Fri 4 Jan at 08:00 (the midnight sleep never ended while suspended);
        rig.clock.setNow(Track1.utc(2030, 1, 4, 8, 0))
        await rig.manager.appDidBecomeActive()

        // Then Fri 4 Jan is emitted.
        let values = await recorder.waitForValues(2)
        XCTAssertEqual(values, [Track1.day(2030, 1, 3), Track1.day(2030, 1, 4)])
    }

    func test_SP_AC54_appDidBecomeActive_severalMidnights_emitsTodayOnce() async {
        // Given the app was in the background from Thu 3 Jan to Mon 7 Jan;
        let rig = makeRig()
        let recorder = await subscribed(rig)

        // When it returns;
        rig.clock.setNow(Track1.utc(2030, 1, 7, 9, 0))
        await rig.manager.appDidBecomeActive()

        // Then only Mon 7 Jan is emitted, not each day in between.
        let values = await settled(recorder, beyond: 2)
        XCTAssertEqual(values, [Track1.day(2030, 1, 3), Track1.day(2030, 1, 7)])
    }

    func test_SP_AC54_appDidBecomeActive_sameDay_noEmission() async {
        // Given the app went to the background at 23:00 on Thu 3 Jan;
        let rig = makeRig()
        let recorder = await subscribed(rig)

        // When it returns at 23:45 the same day;
        rig.clock.setNow(Track1.utc(2030, 1, 3, 23, 45))
        await rig.manager.appDidBecomeActive()

        // Then nothing new is emitted (equal values dropped).
        let values = await settled(recorder, beyond: 1)
        XCTAssertEqual(values, [Track1.day(2030, 1, 3)])
    }

    func test_SP_AC54_appDidBecomeActive_rereadsTheClock_today() async {
        // Given today() was Thu 3 Jan; When the app returns on Fri 4 Jan;
        let rig = makeRig()
        rig.clock.setNow(Track1.utc(2030, 1, 4, 8, 0))
        await rig.manager.appDidBecomeActive()

        // Then today() is Fri 4 Jan.
        XCTAssertEqual(rig.manager.today(), Track1.day(2030, 1, 4))
    }

    // MARK: Time changes (SP AC-42)

    func test_SP_AC42_clockChangedForward_emitsTheNewDay() async {
        // Given the app is open on Thu 3 Jan;
        let rig = makeRig()
        let recorder = await subscribed(rig)

        // When the user sets the clock to Sat 5 Jan;
        rig.clock.setNow(Track1.utc(2030, 1, 5, 10, 0))
        rig.timeChanges.send(.clockChanged)

        // Then Sat 5 Jan is emitted.
        let values = await recorder.waitForValues(2)
        XCTAssertEqual(values, [Track1.day(2030, 1, 3), Track1.day(2030, 1, 5)])
    }

    func test_SP_AC42_clockSetBack_emitsTheEarlierDay() async {
        // Given the app is open on Thu 3 Jan 2030;
        let rig = makeRig()
        let recorder = await subscribed(rig)

        // When the clock is set back to Sat 29 Dec 2029 (before sprint 1 starts);
        rig.clock.setNow(Track1.utc(2029, 12, 29, 10, 0))
        rig.timeChanges.send(.clockChanged)

        // Then the earlier day is emitted (it differs from the last value); the sprint never moves back
        // (that is SprintWindowPolicy's job, tested there), the DayManager just reports the day.
        let values = await recorder.waitForValues(2)
        XCTAssertEqual(values, [Track1.day(2030, 1, 3), Track1.day(2029, 12, 29)])
        XCTAssertEqual(rig.manager.today(), Track1.day(2029, 12, 29))
    }

    func test_SP_AC42_clockSetBack_thenMidnight_emitsAgain() async {
        // Given the clock was set back to Sat 29 Dec 2029 at 23:00 and that day was emitted;
        let rig = makeRig()
        let recorder = await subscribed(rig)
        rig.clock.setNow(Track1.utc(2029, 12, 29, 23, 0))
        rig.timeChanges.send(.clockChanged)
        _ = await recorder.waitForValues(2)

        // When midnight passes on the new clock (the manager may re-arm on the change; every sleep is ended);
        _ = await track1WaitUntil { rig.clock.pendingSleepCount >= 1 }
        rig.clock.setNow(Track1.utc(2029, 12, 30, 0, 0, 1))
        rig.clock.fireSleeps()

        // Then Sun 30 Dec 2029 is emitted.
        let values = await recorder.waitForValues(3)
        XCTAssertEqual(values, [Track1.day(2030, 1, 3), Track1.day(2029, 12, 29), Track1.day(2029, 12, 30)])
    }

    func test_SP_AC42_timeZoneChanged_sameInstant_emitsTheDayInTheNewZone() async {
        // Given the app is open at 3 Jan 2030 23:00 UTC (Thu 3 Jan in London);
        let rig = makeRig(timeZone: "Europe/London")
        let recorder = await subscribed(rig)

        // When the user flies to Auckland, where it is already Fri 4 Jan;
        rig.clock.setCalendar(Track1.gregorian(timeZone: "Pacific/Auckland"))
        rig.timeChanges.send(.timeZoneChanged)

        // Then Fri 4 Jan is emitted.
        let values = await recorder.waitForValues(2)
        XCTAssertEqual(values, [Track1.day(2030, 1, 3), Track1.day(2030, 1, 4)])
    }

    func test_SP_AC42_calendarDayChanged_emitsTheNewDay() async {
        // Given the app is open on Thu 3 Jan; When the system reports a calendar day change at Fri 4 Jan 00:00;
        let rig = makeRig()
        let recorder = await subscribed(rig)
        rig.clock.setNow(Track1.utc(2030, 1, 4, 0, 0))
        rig.timeChanges.send(.calendarDayChanged)

        // Then Fri 4 Jan is emitted.
        let values = await recorder.waitForValues(2)
        XCTAssertEqual(values, [Track1.day(2030, 1, 3), Track1.day(2030, 1, 4)])
    }

    func test_SP_AC42_timeChange_sameDay_noEmission() async {
        // Given the app is open on Thu 3 Jan at 23:00 UTC;
        let rig = makeRig()
        let recorder = await subscribed(rig)

        // When the clock is adjusted by ten minutes (still Thu 3 Jan);
        rig.clock.setNow(Track1.utc(2030, 1, 3, 23, 10))
        rig.timeChanges.send(.clockChanged)

        // Then nothing new is emitted.
        let values = await settled(recorder, beyond: 1)
        XCTAssertEqual(values, [Track1.day(2030, 1, 3)])
    }

    func test_SP_AC42_midnightAndTimeChange_sameNewDay_emittedOnce() async {
        // Given the app is open on Thu 3 Jan;
        let rig = makeRig()
        let recorder = await subscribed(rig)

        // When midnight passes and the system also reports the day change;
        rig.clock.setNow(Track1.utc(2030, 1, 4, 0, 0, 1))
        rig.clock.fireSleeps()
        rig.timeChanges.send(.calendarDayChanged)
        await rig.manager.appDidBecomeActive()

        // Then Fri 4 Jan is emitted once.
        let values = await settled(recorder, beyond: 2)
        XCTAssertEqual(values, [Track1.day(2030, 1, 3), Track1.day(2030, 1, 4)])
    }
}
