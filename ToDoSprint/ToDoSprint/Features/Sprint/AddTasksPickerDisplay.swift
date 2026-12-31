import Foundation

/// One bucket section of S-04. TSD SP 8.4.
struct PickerSectionDisplay: Identifiable, Hashable, Sendable {
    let id: BucketID
    /// The bucket name.
    let title: String
    /// Context `.picker`; the meta line repeats the bucket name (SP UX 4.1).
    let rows: [TaskRowDisplay]
}
