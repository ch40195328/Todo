import SwiftUI

/// S-10 Expired, pushed from S-07. Shell only (iteration 3 stub step); Track B lays it out.
/// The sheets come in as builder closures (PATTERNS 7); they run inside `body` and must not do real work.
struct ExpiredListView: View {
    @State private var viewModel: ExpiredListViewModel
    private let extendBuilder: @MainActor (TaskID, ExtendHost) -> AnyView
    private let detailsBuilder: @MainActor (TaskID) -> AnyView

    init(
        viewModel: ExpiredListViewModel,
        extendBuilder: @escaping @MainActor (TaskID, ExtendHost) -> AnyView,
        detailsBuilder: @escaping @MainActor (TaskID) -> AnyView
    ) {
        _viewModel = State(initialValue: viewModel)
        self.extendBuilder = extendBuilder
        self.detailsBuilder = detailsBuilder
    }

    var body: some View {
        List {}
            .navigationTitle(viewModel.title)
    }
}
