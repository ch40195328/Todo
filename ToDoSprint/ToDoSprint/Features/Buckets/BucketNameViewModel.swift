import Foundation
import Observation

/// S-09 Bucket name sheet, create and rename. TSD BT 8.3.
@MainActor
@Observable
final class BucketNameViewModel {
    let mode: BucketNameMode
    /// Prefilled in rename mode; never cleared on failure (AC-20).
    var name: String
    /// The S-09 message for a `BucketNameError` (one at a time); cleared when the text is edited.
    private(set) var inlineError: String? = nil
    private(set) var isSaving = false
    /// O-5 text variant: "Couldn't save" / "Your changes are still here. Try again." ("Try Again", "OK").
    private(set) var alert: SaveErrorAlert? = nil
    /// Set when the sheet should close: the created or renamed bucket.
    private(set) var didFinish: BucketID? = nil

    private let interactor: any BucketNameInteractor

    init(interactor: any BucketNameInteractor, mode: BucketNameMode) {
        self.interactor = interactor
        self.mode = mode
        switch mode {
        case .create: name = ""
        case .rename(_, let currentName): name = currentName
        }
    }

    /// "New bucket" / "Rename bucket".
    var title: String {
        fatalError("Iteration 1 stub")
    }

    /// "32 of 40" once the trimmed name has at least `Bucket.maxNameLength - 10` characters; else nil (DP-3 B).
    var nameCounterText: String? {
        fatalError("Iteration 1 stub")
    }

    /// "Save" or the return key.
    func save() async {
        fatalError("Iteration 1 stub")
    }

    /// O-5 "Try Again": repeats the save with the same name.
    func retryAfterAlert() async {
        fatalError("Iteration 1 stub")
    }

    /// O-5 "OK".
    func dismissAlert() {
        fatalError("Iteration 1 stub")
    }
}
