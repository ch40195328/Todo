import Foundation

/// Maps `BucketRecord` <-> `Bucket` for `SwiftDataBucketManager` (TSD BT 3).
enum BucketRecordMapper {
    static func bucket(from record: BucketRecord) -> Bucket {
        Bucket(id: BucketID(rawValue: record.id), name: record.name, createdAt: record.createdAt)
    }

    /// Writes every field, including the id and `createdAt` (used by insert and restore).
    static func write(_ bucket: Bucket, to record: BucketRecord) {
        record.id = bucket.id.rawValue
        record.name = bucket.name
        record.createdAt = bucket.createdAt
    }

    /// Creation order. Records created in the same instant keep the order the store returned them
    /// in (insertion order).
    static func buckets(from records: [BucketRecord]) -> [Bucket] {
        records.map(bucket(from:))
            .enumerated()
            .sorted { lhs, rhs in
                lhs.element.createdAt == rhs.element.createdAt
                    ? lhs.offset < rhs.offset
                    : lhs.element.createdAt < rhs.element.createdAt
            }
            .map(\.element)
    }
}
