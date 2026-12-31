import Foundation
import Synchronization

/// A shared, ordered log of the writes several fakes received, so a test can check the order across
/// Managers (SP TSD 5.4: the schedule is written before the tasks). Track A, iteration 3.
final class FakeEventLog: Sendable {
    enum Event: Hashable, Sendable {
        case replaceSchedule
        case replaceIfUnchanged
    }

    private let events = Mutex<[Event]>([])

    init() {}

    var recorded: [Event] { events.withLock { $0 } }

    func append(_ event: Event) {
        events.withLock { $0.append(event) }
    }
}
