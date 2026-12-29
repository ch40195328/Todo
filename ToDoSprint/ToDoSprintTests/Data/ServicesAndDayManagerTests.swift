import Foundation
import SwiftData
import XCTest
@testable import ToDoSprint

/// Services and DefaultDayManager (BT TSD 4.1, SP TSD 4.2 iteration 0 subset).
final class ServicesAndDayManagerTests: XCTestCase {

    func test_SwiftDataPersistenceService_inMemory_cachesTheContainer() throws {
        // Given an in-memory persistence service; When container() is called twice;
        // Then the same container is returned (opened once, cached on success).
        let persistence = SwiftDataPersistenceService(inMemory: true)

        let first = try persistence.container()
        let second = try persistence.container()

        XCTAssertTrue(first === second)
        XCTAssertTrue(persistence.inMemory)
    }

    func test_SwiftDataPersistenceService_inMemory_servicesDoNotShareData() async throws {
        // Given two separate in-memory services; When a schedule is stored through one;
        // Then the other still has none (each test and each UI-test launch starts empty).
        let first = SwiftDataPersistenceService(inMemory: true)
        let second = SwiftDataPersistenceService(inMemory: true)
        _ = try await SwiftDataSprintManager(persistence: first).startFirstSprint(Fixtures.firstScheduleTwoWeeks())

        let other = try await SwiftDataSprintManager(persistence: second).schedule()

        XCTAssertNil(other)
    }

    func test_DefaultDayManager_now_isTheClocksNow() {
        // Given a clock fixed at 31 Dec 2026 11:00 UTC; Then now() is that instant.
        let instant = Fixtures.utc(2026, 12, 31, 11, 0)
        let manager = DefaultDayManager(clock: FakeClockService(now: instant, calendar: Fixtures.gregorian(timeZone: "UTC")))

        XCTAssertEqual(manager.now(), instant)
    }

    func test_DefaultDayManager_today_isTheCivilDayInTheClocksTimeZone_table() {
        let instant = Fixtures.utc(2026, 12, 31, 11, 0)
        let rows: [(timeZone: String, expected: CalendarDay)] = [
            ("UTC", Fixtures.day(2026, 12, 31)),
            ("Pacific/Auckland", Fixtures.day(2027, 1, 1)),
            ("America/Los_Angeles", Fixtures.day(2026, 12, 31)),
        ]
        for row in rows {
            // Given the clock's calendar is in a time zone; When asking for today; Then the civil day there.
            let clock = FakeClockService(now: instant, calendar: Fixtures.gregorian(timeZone: row.timeZone))
            XCTAssertEqual(DefaultDayManager(clock: clock).today(), row.expected, row.timeZone)
        }
    }

    func test_DefaultDayManager_today_rereadsTheClock() {
        // Given today is Thu 31 Dec 2026 in UTC; When the clock passes midnight; Then today is Fri 1 Jan 2027.
        let clock = FakeClockService(now: Fixtures.utc(2026, 12, 31, 23, 59), calendar: Fixtures.gregorian(timeZone: "UTC"))
        let manager = DefaultDayManager(clock: clock)
        XCTAssertEqual(manager.today(), Fixtures.day(2026, 12, 31))

        clock.setNow(Fixtures.utc(2027, 1, 1, 0, 0))

        XCTAssertEqual(manager.today(), Fixtures.day(2027, 1, 1))
    }

    func test_SP_AC27_appDeclaresNoPermissionUsage() throws {
        // Given V1 asks for no device permission; When reading the app's Info.plist (the test host);
        // Then no "...UsageDescription" key is declared, so no permission prompt can appear.
        let info = try XCTUnwrap(Bundle.main.infoDictionary)
        let usageKeys = info.keys.filter { $0.hasSuffix("UsageDescription") }
        XCTAssertEqual(usageKeys, [])
    }
}
