import Foundation

/// One compare-and-replace of `TaskManager.replaceIfUnchanged` (BT TSD 4.2; SP TSD 4.4): `updated` is
/// written only when the stored task still equals `expected`.
struct TaskReplacement: Hashable, Sendable {
    let expected: Task
    let updated: Task
}
