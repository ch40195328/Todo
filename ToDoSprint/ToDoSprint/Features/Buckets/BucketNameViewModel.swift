import Foundation
import Observation

/// S-09 Bucket name sheet, create and rename. TSD BT 8.3.
@MainActor
@Observable
final class BucketNameViewModel {
    let mode: BucketNameMode
    /// Prefilled in rename mode; never cleared on failure (AC-20). Editing it clears the message.
    var name: String {
        didSet {
            if name != oldValue { inlineError = nil }
        }
    }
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
        switch mode {
        case .create: "New bucket"
        case .rename: "Rename bucket"
        }
    }

    /// "32 of 40" once the trimmed name has at least `Bucket.maxNameLength - 10` characters; else nil (DP-3 B).
    var nameCounterText: String? {
        let count = name.trimmingCharacters(in: .whitespacesAndNewlines).count
        guard count >= Bucket.maxNameLength - 10 else { return nil }
        return "\(count) of \(Bucket.maxNameLength)"
    }

    /// "Save" or the return key. The interactor trims and validates; a rule broken shows its message,
    /// a failed write shows O-5, and the typed name stays either way (AC-20).
    func save() async {
        guard !isSaving else { return }
        isSaving = true
        defer { isSaving = false }
        do {
            let bucket = try await saveName()
            didFinish = bucket.id
        } catch let error as BucketNameError {
            inlineError = Self.message(for: error)
        } catch TaskActionError.bucketNotFound {
            // Renamed after it was deleted elsewhere: nothing to rename, so the sheet closes.
            if case .rename(let id, _) = mode { didFinish = id }
        } catch {
            alert = SaveErrorAlert(title: "Couldn't save", message: "Your changes are still here. Try again.")
        }
    }

    /// O-5 "Try Again": repeats the save with the same name.
    func retryAfterAlert() async {
        alert = nil
        await save()
    }

    /// O-5 "OK".
    func dismissAlert() {
        alert = nil
    }

    private func saveName() async throws -> Bucket {
        switch mode {
        case .create:
            try await interactor.createBucket(named: name)
        case .rename(let id, _):
            try await interactor.renameBucket(id, to: name)
        }
    }

    /// S-09 copy (BT UX 5).
    static func message(for error: BucketNameError) -> String {
        switch error {
        case .empty: "Add a name."
        case .tooLong(let limit): "Names can be up to \(limit) characters."
        case .reserved: "“\(Bucket.reservedName)” is used by the app. Pick another name."
        case .duplicate(let existingName): "You already have a bucket called “\(existingName)”."
        }
    }
}
