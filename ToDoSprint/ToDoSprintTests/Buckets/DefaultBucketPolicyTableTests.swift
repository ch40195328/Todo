import Foundation
import XCTest
@testable import ToDoSprint

/// DefaultBucketPolicy (BT TSD 6.4), owned by Track 1: `.bucketDetail(id)` if it exists, else the last used
/// bucket if it exists, else the first bucket in creation order, else nil (inline bucket, AC-30). Table-driven.
final class DefaultBucketPolicyTableTests: XCTestCase {

    private let inbox = BucketFixtures.bucket(1, "Inbox", minute: 0)
    private let work = BucketFixtures.bucket(2, "Work", minute: 1)
    private let home = BucketFixtures.bucket(3, "Home", minute: 2)
    private let gone = BucketFixtures.id(9)

    private struct Row {
        let name: String
        let origin: TaskEditorOrigin
        let buckets: [Bucket]
        let lastUsed: BucketID?
        let expected: BucketID?
        let line: UInt
    }

    func test_BT_AC6_AC12_AC30_AC41_defaultBucket_table() {
        let all = [inbox, work, home]
        let rows: [Row] = [
            Row(name: "AC-6 fresh install, no task yet: first bucket (Inbox)", origin: .myBuckets, buckets: all, lastUsed: nil, expected: inbox.id, line: #line),
            Row(name: "AC-6 last used bucket wins from My Buckets", origin: .myBuckets, buckets: all, lastUsed: home.id, expected: home.id, line: #line),
            Row(name: "AC-12 bucket detail origin beats last used", origin: .bucketDetail(work.id), buckets: all, lastUsed: home.id, expected: work.id, line: #line),
            Row(name: "AC-12 bucket detail of a deleted bucket falls back to last used", origin: .bucketDetail(gone), buckets: all, lastUsed: home.id, expected: home.id, line: #line),
            Row(name: "AC-41 last used deleted: first remaining in creation order", origin: .myBuckets, buckets: [work, home], lastUsed: inbox.id, expected: work.id, line: #line),
            Row(name: "AC-41 detail and last used both gone: first in creation order", origin: .bucketDetail(gone), buckets: [work, home], lastUsed: inbox.id, expected: work.id, line: #line),
            Row(name: "AC-30 no buckets: nil (ask inline)", origin: .myBuckets, buckets: [], lastUsed: inbox.id, expected: nil, line: #line),
            Row(name: "AC-30 no buckets from bucket detail: nil", origin: .bucketDetail(gone), buckets: [], lastUsed: nil, expected: nil, line: #line),
        ]
        for row in rows {
            // Given the buckets (creation order) and the last used bucket; When a new task opens from the origin;
            // Then the default bucket is as expected.
            let result = DefaultBucketPolicy.defaultBucketID(origin: row.origin, buckets: row.buckets, lastUsedBucketID: row.lastUsed)
            XCTAssertEqual(result, row.expected, row.name, line: row.line)
        }
    }
}
