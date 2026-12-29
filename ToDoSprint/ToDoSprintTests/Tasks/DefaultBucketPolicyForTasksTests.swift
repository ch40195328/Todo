import Foundation
import XCTest
@testable import ToDoSprint

/// DefaultBucketPolicy (BT TSD 6.4) from the task editor's side: the origin bucket wins, else the last
/// used bucket, else the first bucket in creation order, else nil (ask inline, AC-30).
/// Named "ForTasks" so it cannot clash with a Track 1 suite of the same policy.
final class DefaultBucketPolicyForTasksTests: XCTestCase {

    private typealias F = TasksFixtures

    private struct Row {
        let name: String
        let origin: TaskEditorOrigin
        let buckets: [Bucket]
        let lastUsed: BucketID?
        let expected: BucketID?
    }

    func test_BT_AC6_AC12_AC30_AC41_defaultBucket_table() {
        // Given each origin, bucket list (creation order) and last used bucket;
        // When the policy runs; Then the expected default bucket.
        let all = F.allBuckets
        let deleted = F.bucketID(99)
        let rows: [Row] = [
            Row(name: "AC-12 bucket detail origin wins over last used",
                origin: .bucketDetail(F.work.id), buckets: all, lastUsed: F.home.id, expected: F.work.id),
            Row(name: "AC-12 bucket detail origin, no last used",
                origin: .bucketDetail(F.home.id), buckets: all, lastUsed: nil, expected: F.home.id),
            Row(name: "bucket detail origin of a deleted bucket falls back to last used",
                origin: .bucketDetail(deleted), buckets: all, lastUsed: F.home.id, expected: F.home.id),
            Row(name: "bucket detail origin of a deleted bucket, no last used: first bucket",
                origin: .bucketDetail(deleted), buckets: all, lastUsed: nil, expected: F.inbox.id),
            Row(name: "AC-6 My Buckets: last used bucket",
                origin: .myBuckets, buckets: all, lastUsed: F.home.id, expected: F.home.id),
            Row(name: "AC-6 My Buckets before any task: first bucket (Inbox on a fresh install)",
                origin: .myBuckets, buckets: all, lastUsed: nil, expected: F.inbox.id),
            Row(name: "AC-41 last used deleted: first remaining bucket in creation order",
                origin: .myBuckets, buckets: [F.work, F.home], lastUsed: deleted, expected: F.work.id),
            Row(name: "AC-41 last used deleted, one bucket left",
                origin: .myBuckets, buckets: [F.home], lastUsed: deleted, expected: F.home.id),
            Row(name: "AC-30 no bucket at all from My Buckets: nil",
                origin: .myBuckets, buckets: [], lastUsed: nil, expected: nil),
            Row(name: "AC-30 no bucket, stale last used: nil",
                origin: .myBuckets, buckets: [], lastUsed: deleted, expected: nil),
            Row(name: "AC-30 no bucket, stale bucket detail origin: nil",
                origin: .bucketDetail(deleted), buckets: [], lastUsed: nil, expected: nil),
        ]
        for row in rows {
            XCTAssertEqual(DefaultBucketPolicy.defaultBucketID(origin: row.origin, buckets: row.buckets,
                                                               lastUsedBucketID: row.lastUsed),
                           row.expected, row.name)
        }
    }
}
