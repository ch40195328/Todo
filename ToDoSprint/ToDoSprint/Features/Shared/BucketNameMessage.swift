import Foundation

/// The S-09 wording for a broken bucket name rule (BT UX 5; BT TSD 8.3, 8.4). Used by S-09 and by the
/// inline bucket name in S-05 (AC-30), so the two cannot drift apart. Pure.
enum BucketNameMessage {
    static func text(for error: BucketNameError) -> String {
        switch error {
        case .empty: "Add a name."
        case .tooLong(let limit): "Names can be up to \(limit) characters."
        case .reserved: "“\(Bucket.reservedName)” is used by the app. Pick another name."
        case .duplicate(let existingName): "You already have a bucket called “\(existingName)”."
        }
    }
}
