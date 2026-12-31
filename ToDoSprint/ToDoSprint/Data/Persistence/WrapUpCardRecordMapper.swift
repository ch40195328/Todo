import Foundation

/// Maps `WrapUpCardRecord` <-> `WrapUpCardMemory` for `SwiftDataSprintManager` (SC TSD 4), by the
/// yyyymmdd day-key rule.
enum WrapUpCardRecordMapper {
    /// Nil when the start key is missing or not a real day ("no memory").
    static func memory(from record: WrapUpCardRecord) -> WrapUpCardMemory? {
        guard let start = DayKey.day(from: record.sprintStartDayKey) else { return nil }
        return WrapUpCardMemory(sprintStart: start, isCompact: record.isCompact)
    }

    static func write(_ memory: WrapUpCardMemory, to record: WrapUpCardRecord) {
        record.sprintStartDayKey = DayKey.key(for: memory.sprintStart)
        record.isCompact = memory.isCompact
    }

    /// With several records (defensive) the latest sprint start wins.
    static func storedMemory(in records: [WrapUpCardRecord]) -> WrapUpCardMemory? {
        records.compactMap(memory(from:)).max { $0.sprintStart < $1.sprintStart }
    }

    /// The record whose memory `storedMemory(in:)` returns, else any record.
    static func winningRecord(in records: [WrapUpCardRecord]) -> WrapUpCardRecord? {
        let mapped = records.compactMap { record in memory(from: record).map { (record, $0) } }
        return mapped.max { $0.1.sprintStart < $1.1.sprintStart }?.0 ?? records.first
    }
}
