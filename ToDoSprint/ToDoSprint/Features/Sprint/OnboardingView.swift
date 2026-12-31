import SwiftUI

/// S-01: title, body, checkmark list, footer and the "Start my first sprint" button.
/// Full screen with no Close or Skip. At accessibility sizes the button moves to the end of the scroll content.
struct OnboardingView: View {
    /// Owned as state so a rebuilt View keeps the selection and the alert.
    @State private var viewModel: OnboardingViewModel

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(viewModel: OnboardingViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        List {
            Section {
                intro
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            Section {
                ForEach(viewModel.rows) { row in
                    OnboardingLengthRow(row: row) { viewModel.select(row.length) }
                }
            }
            Section {
                footer
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            .listSectionSpacing(.compact)
            if dynamicTypeSize.isAccessibilitySize {
                Section {
                    startButton
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                }
            }
        }
        .listStyle(.insetGrouped)
        .safeAreaInset(edge: .bottom) {
            if !dynamicTypeSize.isAccessibilitySize {
                startButton
                    .padding(.horizontal, 20)
                    .padding(.bottom, 8)
            }
        }
        .alert(
            viewModel.alert?.title ?? "",
            isPresented: alertIsPresented,
            presenting: viewModel.alert
        ) { _ in
            Button(viewModel.alertRetryTitle) { start() }
            Button(viewModel.alertDismissTitle, role: .cancel) { viewModel.dismissAlert() }
        } message: { alert in
            Text(alert.message)
        }
        .task { await viewModel.load() }
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(viewModel.title)
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)
            Text(viewModel.bodyText)
                .font(.body)
                .foregroundStyle(.secondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// A plain text row, not a `Section` footer: the system audit reports a List section footer as
    /// "Dynamic Type font sizes are partially unsupported", while a row's text scales at every size.
    private var footer: some View {
        Text(viewModel.footerText)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .listRowInsets(EdgeInsets(top: 0, leading: 20, bottom: 8, trailing: 20))
    }

    /// The label wraps instead of truncating at large text sizes.
    private var startButton: some View {
        Button(action: start) {
            Text(viewModel.startButtonTitle)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .buttonStyle(.glassProminent)
        .controlSize(.large)
        .disabled(viewModel.isStarting)
        .accessibilityIdentifier("onboarding.start")
    }

    private var alertIsPresented: Binding<Bool> {
        Binding(
            get: { viewModel.alert != nil },
            set: { isPresented in
                if !isPresented { viewModel.dismissAlert() }
            }
        )
    }

    private func start() {
        _Concurrency.Task { await viewModel.start() }
    }
}
