import Foundation

/// How S-09 opens: create, or rename with the current name prefilled. TSD BT 8.3.
enum BucketNameMode: Hashable, Sendable {
    case create
    case rename(BucketID, currentName: String)
}
