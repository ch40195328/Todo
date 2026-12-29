import Foundation
import Observation

/// S-07 My Buckets. TSD BT 8.1, iteration 1 subset (no Expired row, no undo).
@MainActor
@Observable
final class BucketListViewModel {
    enum State: Equatable {
        case loading
        /// "No buckets" / "Buckets keep your tasks organised. Every task lives in one." (AC-31).
        case noBuckets(EmptyStateDisplay)
        case loaded(BucketListDisplay)
    }

    private(set) var state: State = .loading
    /// Set by `requestDelete(_:)`; drives O-4.
    private(set) var deletionPrompt: BucketDeletionPrompt? = nil
    /// The row just created; highlighted briefly and given VoiceOver focus (DP-1 A).
    private(set) var highlightedBucketID: BucketID? = nil
    /// O-5 action variant: "Couldn't save" / "Nothing was changed. Try again." ("Try Again", "OK").
    private(set) var alert: SaveErrorAlert? = nil
    /// The sheet shown over S-07; set to nil when it closes.
    var presented: BucketListSheet? = nil

    private let interactor: any BucketListInteractor

    init(interactor: any BucketListInteractor) {
        self.interactor = interactor
    }

    /// Follows `bucketListUpdates()` and maps each snapshot.
    func load() async {
        fatalError("Iteration 1 stub")
    }

    /// Reads the deletion summary and sets `deletionPrompt`.
    func requestDelete(_ bucketID: BucketID) async {
        fatalError("Iteration 1 stub")
    }

    /// Deletes the prompted bucket; on failure shows O-5 with a retry.
    func confirmDelete() async {
        fatalError("Iteration 1 stub")
    }

    /// Clears the prompt without calling anything (AC-5).
    func cancelDelete() {
        fatalError("Iteration 1 stub")
    }

    /// O-5 "Try Again": repeats the failed call.
    func retryAfterAlert() async {
        fatalError("Iteration 1 stub")
    }

    /// O-5 "OK".
    func dismissAlert() {
        fatalError("Iteration 1 stub")
    }

    /// Called through the S-09 closure after a create; the user stays on S-07.
    func bucketCreated(_ bucketID: BucketID) {
        fatalError("Iteration 1 stub")
    }

    /// Clears `highlightedBucketID` after the highlight.
    func highlightEnded() {
        fatalError("Iteration 1 stub")
    }

    /// "New bucket" (toolbar and the No buckets state).
    func newBucket() {
        fatalError("Iteration 1 stub")
    }

    /// "Rename" swipe or context menu.
    func rename(_ bucketID: BucketID) {
        fatalError("Iteration 1 stub")
    }

    /// "+" and the first-task invitation: the task editor, new mode, origin `.myBuckets`.
    func newTask() {
        fatalError("Iteration 1 stub")
    }
}
