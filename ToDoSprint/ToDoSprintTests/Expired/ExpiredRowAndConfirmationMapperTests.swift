import Foundation
import XCTest
@testable import ToDoSprint

/// The S-07 Expired row (EX AC-16, AC-24, AC-34, AC-38; BT TSD 8.1) and the O-6 bar selection
/// (EX TSD 8.5; BT TSD 8.5) through their pure mappers: which row or bar shows, not its wording.
final class ExpiredRowAndConfirmationMapperTests: XCTestCase {

    private typealias F = TasksFixtures

    // MARK: S-07 Expired row

    func test_EX_AC16_AC34_expiredRow_hiddenAtZero() {
        // Given no task in Expired; Then there is no Expired row.
        XCTAssertNil(BucketListDisplayMapper.expiredRow(count: 0))
    }

    func test_EX_AC24_expiredRow_badgeIsTheCount() {
        // Given 1 and 4 tasks in Expired; Then the row shows a badge of 1 and 4.
        XCTAssertEqual(BucketListDisplayMapper.expiredRow(count: 1)?.countBadge, 1)
        XCTAssertEqual(BucketListDisplayMapper.expiredRow(count: 4)?.countBadge, 4)
    }

    func test_EX_AC38_listDisplay_carriesTheExpiredRowSeparately_bucketsStayInCreationOrder() {
        // Given a snapshot with 3 expired tasks and buckets Inbox, Work, Home;
        // Then the display has the Expired row (badge 3), laid out apart from the bucket rows, which keep
        // creation order; with 0 expired tasks the row is nil and the bucket rows are the same.
        let buckets = F.allBuckets.map { BucketSummary(bucket: $0, openTaskCount: 1) }

        let withExpired = BucketListDisplayMapper.display(for: BucketListSnapshot(expiredTaskCount: 3, buckets: buckets))
        let without = BucketListDisplayMapper.display(for: BucketListSnapshot(expiredTaskCount: 0, buckets: buckets))

        XCTAssertEqual(withExpired?.expiredRow?.countBadge, 3)
        XCTAssertEqual(withExpired?.rows.map(\.id), [F.inbox.id, F.work.id, F.home.id])
        XCTAssertNil(without?.expiredRow)
        XCTAssertEqual(without?.rows.map(\.id), [F.inbox.id, F.work.id, F.home.id])
    }

    // MARK: O-6 confirmation selection

    func test_EX_O6_confirmation_nilWithoutAnExtendBar_presentForTheNewestOne() {
        // Given bars with only an undo toast and an offer; Then no confirmation;
        // Given two extend confirmations; Then the newest one is shown (by id).
        let undo = TransientBar(id: TransientBarID(rawValue: F.uuid(501)), kind: .undo(.deletedTask(ExpiredFixtures.payInvoice)))
        let offer = TransientBar(id: TransientBarID(rawValue: F.uuid(502)),
                                 kind: .sprintOffer(taskID: ExpiredFixtures.submitExpenses.id, deadlineDay: ExpiredFixtures.tomorrow,
                                                    context: .extend(bucketName: "Work")))
        let older = TransientBar(id: TransientBarID(rawValue: F.uuid(503)),
                                 kind: .extendConfirmation(bucketName: "Home", deadline: .someday))
        let newer = TransientBar(id: TransientBarID(rawValue: F.uuid(504)),
                                 kind: .extendConfirmation(bucketName: "Work", deadline: .firm(ExpiredFixtures.wed16Jan)))

        XCTAssertNil(TransientBarsDisplayMapper.confirmation(from: [undo, offer], locale: Fixtures.gbLocale))
        XCTAssertEqual(TransientBarsDisplayMapper.confirmation(from: [undo, older, newer], locale: Fixtures.gbLocale)?.id, newer.id)
    }
}
