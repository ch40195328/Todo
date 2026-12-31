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
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty {
            return .failure(.empty)
        }
        if name.count > Bucket.maxNameLength {
            return .failure(.tooLong(limit: Bucket.maxNameLength))
        }
        if equalIgnoringCase(name, Bucket.reservedName) {
            return .failure(.reserved)
        }
        let taken = existing.first { bucket in
            bucket.id != excluding && equalIgnoringCase(bucket.name, name)
        }
        if let taken {
            return .failure(.duplicate(existingName: taken.name))
        }
        return .success(name)
    }

    /// Locale-independent, case-insensitive comparison (TSD BT 6.1 rule 5).
    private static func equalIgnoringCase(_ lhs: String, _ rhs: String) -> Bool {
        lhs.compare(rhs, options: .caseInsensitive) == .orderedSame
    }
}
