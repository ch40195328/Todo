import SwiftUI

/// S-09 Bucket name sheet. `onFinished` reports the created or renamed bucket (DP-1).
struct BucketNameView: View {
    @State private var viewModel: BucketNameViewModel
    private let onFinished: @MainActor (BucketID) -> Void

    init(viewModel: BucketNameViewModel, onFinished: @escaping @MainActor (BucketID) -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onFinished = onFinished
    }

    var body: Never {
        fatalError("Iteration 1 stub")
    }
}
