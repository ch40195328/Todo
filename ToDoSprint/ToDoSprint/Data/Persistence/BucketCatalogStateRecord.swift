import Foundation
import SwiftData

/// One row per device store; owned by `SwiftDataBucketManager`. TSD BT 3.
/// `inboxSeeded` makes the Inbox seed happen once, never again (AC-17, AC-31).
@Model
final class BucketCatalogStateRecord {
    var inboxSeeded: Bool = false
    /// The bucket of the most recently created task (BT 3.2, AC-6).
    var lastUsedBucketID: UUID? = nil

    init() {}
}
