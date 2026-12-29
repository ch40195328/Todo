import Foundation

/// Bucket name rules (AC-2, AC-21, AC-22, AC-23, AC-50). Pure; only CoreInteractor calls it. TSD BT 6.1.
enum BucketNamePolicy {
    /// The normalized (trimmed) name, or the first rule broken, in this order: empty, too long,
    /// reserved, duplicate of a bucket other than `excluding` (ignoring case).
    static func validate(
        _ rawName: String,
        existing: [Bucket],
        excluding: BucketID?
    ) -> Result<String, BucketNameError> {
        fatalError("Iteration 1 stub")
    }
}
