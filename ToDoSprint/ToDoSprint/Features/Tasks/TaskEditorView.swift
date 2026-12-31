import SwiftUI

/// S-05 Task editor sheet (new and edit) and its expired variant S-12, which switches in place in the
/// same sheet (EX UX 6.3). Large detent; "Cancel" / "Save"; the title is focused in
/// new mode (DESIGN rule 2). Swipe-to-dismiss is blocked while there are unsaved changes (D-17 A);
/// the blocked swipe shows O-7.
struct TaskEditorView: View {
    @State private var viewModel: TaskEditorViewModel
    @FocusState private var focusedField: Field?
    @Environment(\.dismiss) private var dismiss
    /// S-11 pushed inside S-12 (EX TSD 7.1); runs inside `body` and must not do real work.
    private let extendBuilder: @MainActor (TaskID, ExtendHost) -> AnyView

    private enum Field: Hashable { case title, newBucketName }

    init(viewModel: TaskEditorViewModel, extendBuilder: @escaping @MainActor (TaskID, ExtendHost) -> AnyView) {
        _viewModel = State(initialValue: viewModel)
        self.extendBuilder = extendBuilder
    }

    var body: some View {
        NavigationStack {
            Form {
                titleSection
                Section {
                    TaskEditorChips(viewModel: viewModel)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                }
                if viewModel.isNewBucketNameShown {
                    newBucketSection
                }
                if viewModel.isDeadlineEditable, viewModel.isDeadlineSectionExpanded {
                    TaskEditorDeadlineSection(viewModel: viewModel)
                }
                if let details = viewModel.expiredDetails {
                    TaskEditorExpiredDetailsSection(details: details)
                }
                if let caption = viewModel.caption {
                    Section {} footer: {
                        Text(caption)
                    }
                }
                if !viewModel.actions.isEmpty {
                    TaskEditorActionsSection(viewModel: viewModel)
                }
            }
            .navigationTitle(viewModel.navigationTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            // S-11 pushed inside S-12 (no sheet on a sheet, EX UX 5).
            .navigationDestination(isPresented: $viewModel.isExtendPresented) {
                if let taskID = viewModel.editedTaskID {
                    extendBuilder(taskID, viewModel.pushedExtendHost)
                }
            }
        }
        .interactiveDismissDisabled(viewModel.hasUnsavedChanges)
        // A blocked swipe asks like "Cancel" does (APP-FLOW S-05, O-7).
        .onSheetDismissAttempt { viewModel.cancel() }
        .modifier(TaskEditorPrompts(viewModel: viewModel))
        .onChange(of: viewModel.didClose) { _, closed in
            guard closed else { return }
            if let announcement = viewModel.closeAnnouncement { Self.announceAfterClose(announcement) }
            dismiss()
        }
        .onChange(of: viewModel.titleMessage) { _, message in
            guard let message else { return }
            AccessibilityNotification.Announcement(message).post()
            focusedField = .title
        }
        .onChange(of: viewModel.deadlineMessage) { _, message in
            if let message { AccessibilityNotification.Announcement(message).post() }
        }
        .onChange(of: viewModel.bucketNameMessage) { _, message in
            guard let message, viewModel.titleMessage == nil else { return }
            AccessibilityNotification.Announcement(message).post()
            focusedField = .newBucketName
        }
        .onAppear {
            if viewModel.isNewTask { focusedField = .title }
        }
        .task { await viewModel.load() }
    }

    private var titleSection: some View {
        Section {
            TextField(viewModel.titlePlaceholder, text: $viewModel.title, axis: .vertical)
                .font(.body)
                .submitLabel(.done)
                .focused($focusedField, equals: .title)
                .accessibilityLabel(viewModel.titleFieldLabel)
                .accessibilityValue(viewModel.titleAccessibilityValue ?? viewModel.title)
                .accessibilityIdentifier("taskEditor.title")
                .onChange(of: viewModel.title) { oldValue, newValue in
                    guard viewModel.isReturnKeyPress(from: oldValue, to: newValue) else { return }
                    viewModel.title = oldValue
                    save()
                }
        } footer: {
            TaskEditorFieldFooter(message: viewModel.titleMessage, counter: viewModel.titleCounterText)
        }
    }

    /// No bucket exists (AC-30): "New bucket name", prefilled "Inbox", with the S-09 rules and counter.
    private var newBucketSection: some View {
        Section {
            TextField(viewModel.newBucketNameLabel, text: $viewModel.newBucketName)
                .textInputAutocapitalization(.words)
                .focused($focusedField, equals: .newBucketName)
                .accessibilityLabel(viewModel.newBucketNameLabel)
                .accessibilityValue(viewModel.newBucketNameAccessibilityValue ?? viewModel.newBucketName)
                .accessibilityIdentifier("taskEditor.newBucketName")
        } header: {
            Text(viewModel.newBucketNameLabel)
        } footer: {
            TaskEditorFieldFooter(message: viewModel.bucketNameMessage, counter: viewModel.newBucketNameCounterText)
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button(viewModel.cancelTitle, action: viewModel.cancel)
                .accessibilityIdentifier("taskEditor.cancel")
        }
        ToolbarItem(placement: .confirmationAction) {
            Button(viewModel.saveTitle, action: save)
                .disabled(viewModel.isSaving)
                .accessibilityIdentifier("taskEditor.save")
        }
    }

    /// High priority, so the screen change of the closing sheet does not cut it off.
    private static func announceAfterClose(_ text: String) {
        var announcement = AttributedString(text)
        announcement.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(announcement).post()
    }

    private func save() {
        _Concurrency.Task { await viewModel.save() }
    }
}
