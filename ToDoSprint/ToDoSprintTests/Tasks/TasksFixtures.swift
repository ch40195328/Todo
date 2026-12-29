import Foundation
@testable import ToDoSprint

/// Track 2 test data (bucket detail and task editor). Uses the APP-FLOW example calendar placed in
/// 2029/2030 so the weekdays are real: today is Thu 3 Jan 2030 (day 5 of sprint 1, Sun 30 Dec to Sat 12 Jan).
/// Buckets "Inbox", "Work", "Home"; tasks "Call bank", "Renew passport", "Book dentist" (BT UX example data).
/// Every value is written out by hand; nothing reads the real clock.
enum TasksFixtures {
    /// Thu 3 Jan 2030.
    static let today = Fixtures.day(2030, 1, 3)
    /// Wed 2 Jan 2030.
    static let yesterday = Fixtures.day(2030, 1, 2)
    /// Fri 4 Jan 2030.
    static let tomorrow = Fixtures.day(2030, 1, 4)
    /// Thu 10 Jan 2030.
    static let thu10Jan = Fixtures.day(2030, 1, 10)
    /// Wed 16 Jan 2030.
    static let wed16Jan = Fixtures.day(2030, 1, 16)
    /// The instant `FakeDayManager.now()` returns: Thu 3 Jan 2030, 09:30 UTC.
    static let now = Fixtures.utc(2030, 1, 3, 9, 30)

    /// A fixed UUID, so ids are deterministic: 00000000-0000-0000-0000-<n, 12 digits>.
    static func uuid(_ number: Int) -> UUID {
        let text = String(format: "00000000-0000-0000-0000-%012d", number)
        guard let uuid = UUID(uuidString: text) else {
            preconditionFailure("invalid fixture UUID \(text)")
        }
        return uuid
    }

    static func bucketID(_ number: Int) -> BucketID { BucketID(rawValue: uuid(number)) }
    static func taskID(_ number: Int) -> TaskID { TaskID(rawValue: uuid(1000 + number)) }

    /// A valid effort; crashes with a message (not a force unwrap) if the entity rejects it.
    static func effort(_ points: Int) -> Effort {
        guard let effort = Effort(points: points) else {
            preconditionFailure("Effort(points: \(points)) returned nil in a fixture")
        }
        return effort
    }

    // MARK: Buckets, creation order Inbox, Work, Home

    static let inbox = Bucket(id: bucketID(1), name: "Inbox", createdAt: Fixtures.utc(2029, 12, 30, 8))
    static let work = Bucket(id: bucketID(2), name: "Work", createdAt: Fixtures.utc(2029, 12, 30, 9))
    static let home = Bucket(id: bucketID(3), name: "Home", createdAt: Fixtures.utc(2029, 12, 31, 9))
    static var allBuckets: [Bucket] { [inbox, work, home] }

    // MARK: Tasks

    static func task(
        _ number: Int,
        title: String,
        effort points: Int = 1,
        deadline: Deadline = .someday,
        bucket: Bucket = work,
        createdAt: Date = Fixtures.utc(2030, 1, 1, 12)
    ) -> ToDoSprint.Task {
        ToDoSprint.Task(id: taskID(number), title: title, effort: effort(points), deadline: deadline,
                        bucketID: bucket.id, createdAt: createdAt)
    }

    /// "Call bank", 2h, Firm, due Thu 10 Jan, Work.
    static let callBank = task(1, title: "Call bank", effort: 2, deadline: .firm(thu10Jan), bucket: work,
                               createdAt: Fixtures.utc(2030, 1, 1, 10))
    /// "Renew passport", 3h, Soft, due Wed 16 Jan, Home.
    static let renewPassport = task(2, title: "Renew passport", effort: 3, deadline: .soft(wed16Jan), bucket: home,
                                    createdAt: Fixtures.utc(2030, 1, 1, 11))
    /// "Book dentist", 1h, Someday, Home.
    static let bookDentist = task(3, title: "Book dentist", effort: 1, deadline: .someday, bucket: home,
                                  createdAt: Fixtures.utc(2030, 1, 1, 12))

    /// A title of exactly `count` characters.
    static func title(length count: Int) -> String {
        String(repeating: "a", count: count)
    }
}
