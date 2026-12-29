import Foundation
@testable import ToDoSprint

/// Track 1 bucket test data. Every Bucket and Task is written out by hand with explicit dates;
/// the real clock is never read.
enum BucketFixtures {
    static func id(_ n: Int) -> BucketID {
        BucketID(rawValue: uuid(n))
    }

    static func taskID(_ n: Int) -> TaskID {
        TaskID(rawValue: uuid(1000 + n))
    }

    /// A fixed UUID per number, so failures print stable ids.
    static func uuid(_ n: Int) -> UUID {
        let hex = String(format: "%012x", n)
        guard let uuid = UUID(uuidString: "00000000-0000-4000-8000-\(hex)") else {
            preconditionFailure("bad fixture uuid \(n)")
        }
        return uuid
    }

    /// Created on 1 Jan 2030 at 09:00 UTC plus `minute` minutes, so a higher minute is created later.
    static func bucket(_ n: Int, _ name: String, minute: Int = 0) -> Bucket {
        Bucket(id: id(n), name: name, createdAt: Track1.utc(2030, 1, 1, 9, minute))
    }

    static func task(_ n: Int, in bucket: Bucket, title: String = "Task", minute: Int = 0) -> Task {
        Task(
            id: taskID(n),
            title: title,
            effort: .default,
            deadline: .someday,
            bucketID: bucket.id,
            createdAt: Track1.utc(2030, 1, 2, 10, minute)
        )
    }

    /// `n` characters of "a".
    static func name(length n: Int) -> String {
        String(repeating: "a", count: n)
    }

    static func snapshot(_ rows: [(Bucket, Int)]) -> BucketListSnapshot {
        BucketListSnapshot(buckets: rows.map { BucketSummary(bucket: $0.0, openTaskCount: $0.1) })
    }
}
