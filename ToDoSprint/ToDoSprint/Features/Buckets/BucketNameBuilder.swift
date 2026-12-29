import SwiftUI

/// Builds S-09 from its feature protocol (PATTERNS 7).
@MainActor
struct BucketNameBuilder {
    private let interactor: any BucketNameInteractor

    init(interactor: any BucketNameInteractor) {
        self.interactor = interactor
    }

    /// `onFinished` receives the created or renamed bucket.
    func build(mode: BucketNameMode, onFinished: @escaping @MainActor (BucketID) -> Void) -> BucketNameView {
        BucketNameView(viewModel: BucketNameViewModel(interactor: interactor, mode: mode), onFinished: onFinished)
    }
}
