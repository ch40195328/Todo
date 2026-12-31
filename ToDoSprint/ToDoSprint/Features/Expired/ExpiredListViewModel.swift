import Foundation
import Observation

/// The sheets S-10 presents; each is built by a builder closure (PATTERNS 7). EX TSD 8.2.
enum ExpiredSheet: Hashable, Identifiable, Sendable {
    /// S-11 as a sheet.
    case extend(TaskID)
    /// S-12: the task editor in mode `.expired`.
    case details(TaskID)

    var id: Self { self }
}

/// S-10 Expired. TSD EX 8.2. No sprint, move or deadline intent; no selection mode (EX AC-14, AC-30,
/// AC-40). Track B.
@MainActor
@Observable
final class ExpiredListViewModel {
    enum State: Equatable {
        case loading
        case rows([ExpiredTaskRowDisplay])
        /// The list became empty: the View pops to S-07, even when S-10 is not in front; the pop calls
        /// nothing (EX AC-34, AC-47).
        case emptied
    }

    /// "Expired".
    let title = "Expired"
    /// "Tasks whose deadline has passed."
    let caption = "Tasks whose deadline has passed."

    private(set) var state: State = .loading
    /// The sheet shown over S-10; set to nil when it closes.
    var presented: ExpiredSheet? = nil
    /// A row's buttons are disabled until its call returns.
    private(set) var inFlight: Set<TaskID> = []
    /// O-5 "Couldn't save" / "Nothing was changed. Try again."; "Try Again" repeats the call (EX AC-20).
    private(set) var alert: SaveErrorAlert? = nil
    /// "Submit expenses, marked done"; the View posts it.
    private(set) var announcement: String? = nil

    /// The call O-5 "Try Again" repeats.
    @ObservationIgnored private var retry: (@MainActor () async -> Void)?

    private let interactor: any ExpiredListInteractor
    /// Formats the dates; tests pass en_GB.
    let locale: Locale

    init(interactor: any ExpiredListInteractor, locale: Locale = .autoupdatingCurrent) {
        self.interactor = interactor
        self.locale = locale
    }

    /// Follows `expiredListUpdates()`; an empty snapshot sets `.emptied`.
    func load() async {
        for await snapshot in interactor.expiredListUpdates() {
            let next: State = snapshot.items.isEmpty
                ? .emptied
                : .rows(snapshot.items.map {
                    ExpiredTaskRowDisplayMapper.display(for: $0, today: snapshot.today, locale: locale)
                })
            if state != next { state = next }
        }
    }

    /// `PersistenceError` -> `alert`; `TaskActionError.taskNotFound` -> silent.
    func markDone(_ taskID: TaskID) async {
        let title = rowTitle(taskID)
        let succeeded = await perform(taskID, retrying: { [weak self] in await self?.markDone(taskID) }) {
            try await $0.markDone(taskID)
        }
        if succeeded, let title { announcement = "\(title), marked done" }
    }

    /// No prompt (EX AC-11). Errors as `markDone(_:)`.
    func delete(_ taskID: TaskID) async {
        _ = await perform(taskID, retrying: { [weak self] in await self?.delete(taskID) }) {
            try await $0.deleteTask(taskID)
        }
    }

    /// Presents S-11 as a sheet.
    func extend(_ taskID: TaskID) {
        presented = .extend(taskID)
    }

    /// Presents S-12.
    func openDetails(_ taskID: TaskID) {
        presented = .details(taskID)
    }

    /// O-5 "Try Again": repeats the failed call.
    func retryAfterAlert() async {
        let action = retry
        alert = nil
        retry = nil
        await action?()
    }

    /// O-5 "OK".
    func dismissAlert() {
        alert = nil
        retry = nil
    }

    /// The View posted `announcement`.
    func announcementPosted() {
        announcement = nil
    }

    // MARK: - Private

    /// True when the call succeeded. A task gone or no longer fitting is silent; a write failure shows
    /// O-5 with a retry (EX AC-20). A row's buttons stay disabled while its call runs.
    private func perform(
        _ taskID: TaskID,
        retrying action: @escaping @MainActor () async -> Void,
        _ body: (any ExpiredListInteractor) async throws -> Void
    ) async -> Bool {
        guard !inFlight.contains(taskID) else { return false }
        inFlight.insert(taskID)
        defer { inFlight.remove(taskID) }
        do {
            try await body(interactor)
            return true
        } catch is TaskActionError {
            return false
        } catch {
            retry = action
            alert = SaveErrorAlert(title: "Couldn't save", message: "Nothing was changed. Try again.")
            return false
        }
    }

    private func rowTitle(_ taskID: TaskID) -> String? {
        guard case .rows(let rows) = state else { return nil }
        return rows.first { $0.id == taskID }?.title
    }
}
