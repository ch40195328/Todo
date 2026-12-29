import Foundation

/// Inline validation wording for S-05 (TSD BT 8.4; BT UX 5, 6). Pure.
struct TaskEditorMessages: Equatable {
    /// "Add a title to save." / "Titles can be up to 120 characters." (AC-7, AC-23).
    let title: String?
    /// "Pick a date for a Firm or Soft deadline." / "Pick today or a later date." (AC-9, AC-24).
    let deadline: String?

    init(_ error: TaskValidationError) {
        var title: String?
        var deadline: String?
        for issue in error.issues {
            switch issue {
            case .titleEmpty:
                title = "Add a title to save."
            case .titleTooLong(let limit):
                title = "Titles can be up to \(limit) characters."
            case .deadlineDateRequired:
                deadline = "Pick a date for a Firm or Soft deadline."
            case .deadlineDateInPast:
                deadline = "Pick today or a later date."
            case .bucketRequired:
                // The bucket chip always holds an existing bucket, and the inline name covers
                // the no-bucket case (AC-30); no separate message is defined.
                break
            }
        }
        self.title = title
        self.deadline = deadline
    }
}

extension TaskEditorViewModel {
    /// The S-09 wording, for the inline bucket name (AC-30).
    static func message(for error: BucketNameError) -> String {
        switch error {
        case .empty: "Add a name."
        case .tooLong(let limit): "Names can be up to \(limit) characters."
        case .reserved: "“\(Bucket.reservedName)” is used by the app. Pick another name."
        case .duplicate(let existingName): "You already have a bucket called “\(existingName)”."
        }
    }
}
