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
        fatalError("Iteration 1 stub")
    }

    /// "+" and the empty-state button: new mode, origin `.bucketDetail(bucketID)` (AC-12).
    func newTask() {
        fatalError("Iteration 1 stub")
    }

    /// Row tap: edit mode.
    func openTask(_ taskID: TaskID) {
        fatalError("Iteration 1 stub")
    }
}
