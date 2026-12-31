import SwiftUI

/// S-11 Extend, a sheet from S-10 or pushed inside S-12. Shell only (iteration 3 stub step); Track B
/// lays it out.
struct ExtendView: View {
    @State private var viewModel: ExtendViewModel

    init(viewModel: ExtendViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        Form {}
            .navigationTitle("Extend deadline")
    }
}
