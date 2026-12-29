import Foundation
import Observation

/// S-08 Bucket detail. TSD BT 8.2, iteration 1 subset (no row actions, no bucket rename or delete).
@MainActor
@Observable
final class BucketDetailViewModel {
    enum State: Equatable {
        case loading
        /// "Nothing in Work yet" / "Add a task to keep it here." (AC-18).
        case empty(EmptyStateDisplay)
        /// Context `.myBuckets`, ordered (AC-25).
        case tasks([TaskRowDisplay])
        /// The bucket no longer exists; the View pops to S-07.
        case bucketGone
    }

    let bucketID: BucketID
    /// The bucket name.
    private(set) var title: String = ""
    private(set) var state: State = .loading
    /// The task editor sheet, built by the builder closure.
    var presented: TaskEditorLaunch? = nil

    private let interactor: any BucketDetailInteractor
    /// Formats the dates; tests pass en_GB.
    private let locale: Locale

    init(interactor: any BucketDetailInteractor, bucketID: BucketID, locale: Locale = .autoupdatingCurrent) {
        self.interactor = interactor
        self.bucketID = bucketID
        self.locale = locale
    }

    /// Follows `bucketDetailUpdates(for:)` and maps each snapshot.
    func load() async {
        for await snapshot in interactor.bucketDetailUpdates(for: bucketID) {
            apply(snapshot)
        }
    }

    /// "+" and the empty-state button: new mode, origin `.bucketDetail(bucketID)` (AC-12).
    func newTask() {
        presented = TaskEditorLaunch(mode: .new(.bucketDetail(bucketID)))
    }

    /// Row tap: edit mode.
    func openTask(_ taskID: TaskID) {
        presented = TaskEditorLaunch(mode: .edit(taskID))
    }

    /// The "+" toolbar label and the empty-state button.
    var newTaskTitle: String { BucketDetailCopy.newTaskTitle }
    var emptyStateSymbol: String { BucketDetailCopy.emptyStateSymbol }

    // MARK: - Private

    private func apply(_ snapshot: BucketDetailSnapshot?) {
        guard let snapshot else {
            if state != .bucketGone { state = .bucketGone }
            return
        }
        let name = snapshot.bucket.name
        if title != name { title = name }
        let next: State
        if snapshot.tasks.isEmpty {
            next = .empty(BucketDetailCopy.emptyState(bucketName: name))
        } else {
            // The snapshot carries no day yet and the row mapper does not use it in iteration 1.
            let today = CalendarDay(date: Date(), calendar: .autoupdatingCurrent)
            next = .tasks(snapshot.tasks.map {
                TaskRowDisplayMapper.display(for: $0, today: today, context: .myBuckets, locale: locale)
            })
        }
        if state != next { state = next }
    }
}
