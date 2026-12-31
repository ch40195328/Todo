import Foundation

/// What step 2 of the day evaluation found (SP TSD 5.4).
enum ScheduleAdvanceOutcome: Equatable, Sendable {
    /// Before onboarding: nothing to evaluate.
    case noSchedule
    /// The compare-and-set lost every attempt; the next trigger tries again.
    case conflict
    /// The schedule for today, stored (written now or already up to date).
    case advanced(SprintSchedule)
}

/// Steps 2 to 4 of the day evaluation (SP TSD 5.4), used only by `+DayEvaluation`. Every failure is
/// thrown as `DayEvaluationFailure`, which says whether the failed work included an expiry (step 6).
extension CoreInteractor {
    nonisolated static let dayEvaluationAttempts = 3

    /// Step 2: `SprintWindowPolicy.advance` written with `replaceSchedule(expected:with:)`; on a lost
    /// compare-and-set the schedule is re-read and advanced again, at most `dayEvaluationAttempts` times.
    func advanceSchedule(today: CalendarDay) async throws -> ScheduleAdvanceOutcome {
        for _ in 0..<Self.dayEvaluationAttempts {
            let stored: SprintSchedule?
            do {
                stored = try await sprintManager.schedule()
            } catch {
                throw DayEvaluationFailure(underlying: Self.persistenceError(error, or: .loadFailed), includesExpiry: false)
            }
            guard let stored else { return .noSchedule }
            let advanced = SprintWindowPolicy.advance(stored, today: today)
            if advanced == stored { return .advanced(stored) }
            do {
                if try await sprintManager.replaceSchedule(expected: stored, with: advanced) { return .advanced(advanced) }
            } catch {
                let pending = await isExpiryPending(today: today)
                throw DayEvaluationFailure(underlying: Self.persistenceError(error, or: .saveFailed), includesExpiry: pending)
            }
        }
        return .conflict
    }

    /// Steps 3 and 4: expire first, then carry, per task; written with `replaceIfUnchanged`. Skipped
    /// tasks (changed by the user meanwhile) are re-read and recomputed, at most `dayEvaluationAttempts`
    /// writes; the rest wait for the next evaluation.
    func normalizeTasks(schedule: SprintSchedule, today: CalendarDay) async throws {
        var pending = try await tasksForEvaluation()
        for attempt in 1...Self.dayEvaluationAttempts {
            let replacements = pending.compactMap { Self.evaluationReplacement(for: $0, schedule: schedule, today: today) }
            guard !replacements.isEmpty else { return }
            let skipped: Set<TaskID>
            do {
                skipped = try await taskManager.replaceIfUnchanged(replacements)
            } catch {
                let includesExpiry = replacements.contains { $0.expected.expiredOn == nil && $0.updated.expiredOn != nil }
                throw DayEvaluationFailure(underlying: Self.persistenceError(error, or: .saveFailed), includesExpiry: includesExpiry)
            }
            guard !skipped.isEmpty, attempt < Self.dayEvaluationAttempts else { return }
            pending = try await tasksForEvaluation().filter { skipped.contains($0.id) }
        }
    }

    /// `ExpiryPolicy.expire` then `SprintRolloverPolicy.normalize`; nil when nothing changes.
    nonisolated static func evaluationReplacement(for task: Task, schedule: SprintSchedule, today: CalendarDay) -> TaskReplacement? {
        let expired = ExpiryPolicy.expire(task, today: today)
        let normalized = SprintRolloverPolicy.normalize(expired, schedule: schedule)
        return normalized == task ? nil : TaskReplacement(expected: task, updated: normalized)
    }

    private func tasksForEvaluation() async throws -> [Task] {
        do {
            return try await taskManager.tasks()
        } catch {
            throw DayEvaluationFailure(underlying: Self.persistenceError(error, or: .loadFailed), includesExpiry: false)
        }
    }

    /// Whether step 3 would move a task into Expired (step 6, when the schedule write failed).
    private func isExpiryPending(today: CalendarDay) async -> Bool {
        guard let tasks = try? await taskManager.tasks() else { return false }
        return tasks.contains { $0.expiredOn == nil && ExpiryPolicy.expire($0, today: today).expiredOn != nil }
    }

    private nonisolated static func persistenceError(_ error: any Error, or fallback: PersistenceError) -> PersistenceError {
        (error as? PersistenceError) ?? fallback
    }
}
