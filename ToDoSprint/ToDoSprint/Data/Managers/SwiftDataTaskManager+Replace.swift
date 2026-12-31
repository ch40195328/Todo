import Foundation
import SwiftData

/// The day evaluation's compare-and-replace (SP TSD 4.4, 9.3), kept apart so the main file stays small.
extension SwiftDataTaskManager {
    /// Per replacement: written only when the stored record still maps (`TaskRecordMapper`, day keys via
    /// `DayKey`) to exactly `expected`; otherwise skipped, a missing task too. One save for the written
    /// ones; nothing written saves nothing. Returns the skipped IDs. A failed save rolls back everything
    /// and throws `PersistenceError.saveFailed`.
    func replaceIfUnchanged(_ replacements: [TaskReplacement]) async throws -> Set<TaskID> {
        guard !replacements.isEmpty else { return [] }
        let context = try makeContext()
        let byID = recordsByID(try records(in: context))
        var skipped = Set<TaskID>()
        var written = 0
        for replacement in replacements {
            let id = replacement.expected.id
            guard
                replacement.updated.id == id,
                let record = byID[id.rawValue],
                TaskRecordMapper.task(from: record) == replacement.expected
            else {
                skipped.insert(replacement.updated.id)
                continue
            }
            TaskRecordMapper.write(replacement.updated, to: record)
            written += 1
        }
        if written > 0 {
            try save(context)
        }
        return skipped
    }
}
