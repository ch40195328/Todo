import Foundation
import SwiftData

/// One row per bucket; owned by `SwiftDataBucketManager`. TSD BT 3.
/// CloudKit-compatible: defaulted properties, no unique attribute, no relationships.
@Model
final class BucketRecord {
    var id: UUID = UUID()
    var name: String = ""
    var createdAt: Date = Date.distantPast

    init() {}
}
