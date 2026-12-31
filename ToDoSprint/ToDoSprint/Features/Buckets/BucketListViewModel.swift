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

    /// The call O-5 "Try Again" repeats.
    @ObservationIgnored private var retry: (@MainActor () async -> Void)?

    private let interactor: any BucketListInteractor

    init(interactor: any BucketListInteractor) {
        self.interactor = interactor
    }

    /// Follows `bucketListUpdates()` and maps each snapshot.
    func load() async {
        for await snapshot in interactor.bucketListUpdates() {
            let next: State = BucketListDisplayMapper.display(for: snapshot).map(State.loaded)
                ?? .noBuckets(BucketListDisplayMapper.noBuckets)
            if state != next {
                state = next
            }
        }
    }

    /// Reads the deletion summary and sets `deletionPrompt`. A bucket already gone shows nothing.
    func requestDelete(_ bucketID: BucketID) async {
        do {
            let summary = try await interactor.deletionSummary(for: bucketID)
            deletionPrompt = BucketListDisplayMapper.deletionPrompt(bucketID: bucketID, summary: summary)
        } catch TaskActionError.bucketNotFound {
            deletionPrompt = nil
        } catch {
            showAlert { [weak self] in await self?.requestDelete(bucketID) }
        }
    }

    /// Deletes the prompted bucket; on failure shows O-5 with a retry. With no prompt showing
    /// (already cancelled) nothing is deleted (AC-5).
    func confirmDelete() async {
        guard let prompt = deletionPrompt else { return }
        await confirmDelete(prompt.bucketID)
    }

    /// O-4 "Delete Bucket…": deletes the bucket the dialog presented. Takes the id from the dialog, so
    /// it works whether or not the dialog's dismissal (`cancelDelete()`) ran first.
    func confirmDelete(_ bucketID: BucketID) async {
        if deletionPrompt?.bucketID == bucketID { deletionPrompt = nil }
        await delete(bucketID)
    }

    /// Clears the prompt without calling anything (AC-5).
    func cancelDelete() {
        deletionPrompt = nil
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

    /// Called through the S-09 closure after a create; the user stays on S-07.
    func bucketCreated(_ bucketID: BucketID) {
        presented = nil
        highlightedBucketID = bucketID
    }

    /// Clears `highlightedBucketID` after the highlight.
    func highlightEnded() {
        highlightedBucketID = nil
    }

    /// "New bucket" (toolbar and the No buckets state).
    func newBucket() {
        presented = .bucketName(.create)
    }

    /// "Rename" swipe or context menu.
    func rename(_ bucketID: BucketID) {
        guard case .loaded(let display) = state,
              let row = display.rows.first(where: { $0.id == bucketID }) else { return }
        presented = .bucketName(.rename(bucketID, currentName: row.name))
    }

    /// "+" and the first-task invitation: the task editor, new mode, origin `.myBuckets`.
    func newTask() {
        presented = .taskEditor(TaskEditorLaunch(mode: .new(.myBuckets)))
    }

    private func delete(_ bucketID: BucketID) async {
        do {
            try await interactor.deleteBucket(bucketID)
        } catch TaskActionError.bucketNotFound {
            return
        } catch {
            showAlert { [weak self] in await self?.delete(bucketID) }
        }
    }

    private func showAlert(retrying action: @escaping @MainActor () async -> Void) {
        retry = action
        alert = SaveErrorAlert(title: "Couldn't save", message: "Nothing was changed. Try again.")
    }
}
