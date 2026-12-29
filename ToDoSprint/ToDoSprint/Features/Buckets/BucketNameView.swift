import SwiftUI

/// S-09 Bucket name sheet. `onFinished` reports the created or renamed bucket (DP-1).
/// Medium detent, large at accessibility sizes; Cancel closes at once without asking (BT UX 5).
struct BucketNameView: View {
    @State private var viewModel: BucketNameViewModel
    private let onFinished: @MainActor (BucketID) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @FocusState private var isFieldFocused: Bool

    init(viewModel: BucketNameViewModel, onFinished: @escaping @MainActor (BucketID) -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.onFinished = onFinished
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    nameField
                } footer: {
                    footer
                }
            }
            .navigationTitle(viewModel.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
        }
        .presentationDetents(dynamicTypeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        .alert(
            viewModel.alert?.title ?? "",
            isPresented: alertIsPresented,
            presenting: viewModel.alert
        ) { _ in
            Button("Try Again") { run { await viewModel.retryAfterAlert() } }
            Button("OK", role: .cancel) { viewModel.dismissAlert() }
        } message: { alert in
            Text(alert.message)
        }
        .onAppear { isFieldFocused = true }
        .onChange(of: viewModel.inlineError) { _, message in
            guard let message else { return }
            AccessibilityNotification.Announcement(message).post()
        }
        .onChange(of: viewModel.didFinish) { _, bucketID in
            guard let bucketID else { return }
            onFinished(bucketID)
            dismiss()
        }
    }

    private var nameField: some View {
        TextField("Bucket name", text: $viewModel.name)
            .focused($isFieldFocused)
            .textInputAutocapitalization(.words)
            .autocorrectionDisabled(false)
            .submitLabel(.done)
            .onSubmit(save)
            .accessibilityLabel("Bucket name")
            .accessibilityValue(fieldAccessibilityValue)
            .accessibilityIdentifier("bucketName.field")
    }

    @ViewBuilder
    private var footer: some View {
        if viewModel.inlineError != nil || viewModel.nameCounterText != nil {
            VStack(alignment: .leading, spacing: 4) {
                if let message = viewModel.inlineError {
                    Text(message)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("bucketName.error")
                }
                if let counter = viewModel.nameCounterText {
                    Text(counter)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .accessibilityHidden(true)
                        .accessibilityIdentifier("bucketName.counter")
                }
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel") { dismiss() }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button("Save", action: save)
                .disabled(viewModel.isSaving)
                .accessibilityIdentifier("bucketName.save")
        }
    }

    /// The typed name, then the counter ("32 of 40 characters"), read when the field gains focus.
    private var fieldAccessibilityValue: String {
        guard let counter = viewModel.nameCounterText else { return viewModel.name }
        return "\(viewModel.name), \(counter) characters"
    }

    private var alertIsPresented: Binding<Bool> {
        Binding(
            get: { viewModel.alert != nil },
            set: { isPresented in
                if !isPresented { viewModel.dismissAlert() }
            }
        )
    }

    private func save() {
        run { await viewModel.save() }
    }

    private func run(_ action: @escaping @MainActor () async -> Void) {
        _Concurrency.Task { await action() }
    }
}
