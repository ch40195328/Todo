import Foundation
import XCTest
@testable import ToDoSprint

/// TaskRowDisplayMapper (BT TSD 8.0, BT UX 2), context `.myBuckets`, locale pinned to en_GB.
/// Meta line joined with " · ": effort, deadline type, "Due <date>" for Firm or Soft; no bucket name in S-08.
/// VoiceOver label: "<title>. <n hours>, <type>, due <long date>." / "..., Someday, no deadline."
final class TaskRowDisplayMapperTests: XCTestCase {

    private typealias F = TasksFixtures

    private func row(_ task: ToDoSprint.Task, bucketName: String = "Work") -> TaskRowDisplay {
        TaskRowDisplayMapper.display(for: PlacedTask(task: task, bucketName: bucketName), today: F.today,
                                     context: .myBuckets, locale: Fixtures.gbLocale)
    }

    // MARK: Firm (AC-26)

    func test_BT_AC26_firmTask_row_hasFirmLabel_metaAndDate() {
        // Given "Call bank", 2h, Firm, due Thu 10 Jan 2030; When mapped for My Buckets;
        // Then title, "2h", "Thu 10 Jan", the "Firm" label and the meta line "2h · Firm · Due Thu 10 Jan".
        let display = row(F.callBank)

        XCTAssertEqual(display.id, F.callBank.id)
        XCTAssertEqual(display.title, "Call bank")
        XCTAssertEqual(display.effortText, "2h")
        XCTAssertEqual(display.deadlineText, "Thu 10 Jan")
        XCTAssertEqual(display.firmLabel, "Firm")
        XCTAssertEqual(display.metaText, "2h · Firm · Due Thu 10 Jan")
    }

    func test_BT_AC26_firmTask_accessibilityLabel() {
        // Given the same Firm task; Then VoiceOver reads "Call bank. 2 hours, Firm, due Thursday 10 January."
        XCTAssertEqual(row(F.callBank).accessibilityLabel, "Call bank. 2 hours, Firm, due Thursday 10 January.")
    }

    // MARK: Soft

    func test_BT_AC26_softTask_row_noFirmLabel() {
        // Given "Renew passport", 3h, Soft, due Wed 16 Jan; Then no "Firm" label, meta "3h · Soft · Due Wed 16 Jan".
        let display = row(F.renewPassport, bucketName: "Home")

        XCTAssertNil(display.firmLabel)
        XCTAssertEqual(display.effortText, "3h")
        XCTAssertEqual(display.deadlineText, "Wed 16 Jan")
        XCTAssertEqual(display.metaText, "3h · Soft · Due Wed 16 Jan")
        XCTAssertEqual(display.accessibilityLabel, "Renew passport. 3 hours, Soft, due Wednesday 16 January.")
    }

    // MARK: Someday (AC-10)

    func test_BT_AC10_somedayTask_row_noDate_noFirmLabel() {
        // Given "Book dentist", 1h, Someday; Then no date, no "Firm" label, meta "1h · Someday".
        let display = row(F.bookDentist, bucketName: "Home")

        XCTAssertNil(display.deadlineText)
        XCTAssertNil(display.firmLabel)
        XCTAssertEqual(display.effortText, "1h")
        XCTAssertEqual(display.metaText, "1h · Someday")
    }

    func test_BT_AC10_somedayTask_accessibilityLabel_saysNoDeadline() {
        // Given the Someday task; Then VoiceOver reads "Book dentist. 1 hour, Someday, no deadline."
        XCTAssertEqual(row(F.bookDentist, bucketName: "Home").accessibilityLabel,
                       "Book dentist. 1 hour, Someday, no deadline.")
    }

    // MARK: Effort text (AC-8)

    func test_BT_AC8_effortText_1hTo9h_and10hPlus() {
        // Given a Someday task with each effort 1...10; Then "1h" ... "9h", "10h+", and the meta line starts with it.
        for points in 1...10 {
            let display = row(F.task(50 + points, title: "Effort \(points)", effort: points))
            let expected = points == 10 ? "10h+" : "\(points)h"
            XCTAssertEqual(display.effortText, expected, "points \(points)")
            XCTAssertEqual(display.metaText, "\(expected) · Someday", "points \(points)")
        }
    }

    func test_BT_AC8_effort10_accessibility_tenHoursOrMore() {
        // Given a 10-point Firm task due Thu 10 Jan; Then "10h+ · Firm · Due Thu 10 Jan" and VoiceOver "10 hours or more".
        let display = row(F.task(60, title: "Tax return", effort: 10, deadline: .firm(F.thu10Jan)))
        XCTAssertEqual(display.metaText, "10h+ · Firm · Due Thu 10 Jan")
        XCTAssertEqual(display.accessibilityLabel, "Tax return. 10 hours or more, Firm, due Thursday 10 January.")
    }

    func test_BT_rowTitle_isTheStoredTitle_neverShortened() {
        // Given a 120-character title; Then the row title is the full title (the View never truncates).
        let long = F.title(length: 120)
        XCTAssertEqual(row(F.task(61, title: long)).title, long)
    }

    func test_BT_AC26_firmDueToday_stillLabelledFirm() {
        // Given a Firm task due today (Thu 3 Jan); Then it carries "Firm" and "Due Thu 3 Jan".
        let display = row(F.task(62, title: "Pay rent", effort: 1, deadline: .firm(F.today)))
        XCTAssertEqual(display.firmLabel, "Firm")
        XCTAssertEqual(display.metaText, "1h · Firm · Due Thu 3 Jan")
    }
}
