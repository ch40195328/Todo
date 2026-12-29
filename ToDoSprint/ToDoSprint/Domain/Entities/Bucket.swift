import Foundation

struct BucketID: Hashable, Sendable {
    let rawValue: UUID
}

/// A logical grouping of tasks; it never expires (BT 3.1). TSD BT 2.
struct Bucket: Identifiable, Hashable, Sendable {
    let id: BucketID
    /// Trimmed, 1...maxNameLength characters, unique ignoring case.
    var name: String
    let createdAt: Date

    static let maxNameLength = 40
    static let reservedName = "Expired"
    static let inboxName = "Inbox"

    init(id: BucketID, name: String, createdAt: Date) {
        self.id = id
        self.name = name
        self.createdAt = createdAt
    }
}
