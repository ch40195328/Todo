import SwiftUI

/// Chooses between the launch background (with the launch alert), S-01 and the tab shell from
/// `RootViewModel.route` (APP-FLOW 1.1). The destinations come in as builder closures (PATTERNS 7),
/// so this View and its ViewModel know only the route, never the feature types. The closures run
/// inside `body` and must not do real work.
struct RootView: View {
    @State private var viewModel: RootViewModel
    @Environment(\.scenePhase) private var scenePhase
    private let onboarding: @MainActor () -> AnyView
    private let mySprint: @MainActor () -> AnyView
    private let myBuckets: @MainActor () -> AnyView
    private let transientBars: @MainActor () -> AnyView

    init(
        viewModel: RootViewModel,
        onboarding: @escaping @MainActor () -> AnyView,
        mySprint: @escaping @MainActor () -> AnyView,
        myBuckets: @escaping @MainActor () -> AnyView,
        transientBars: @escaping @MainActor () -> AnyView
    ) {
        _viewModel = State(initialValue: viewModel)
        self.onboarding = onboarding
        self.mySprint = mySprint
        self.myBuckets = myBuckets
        self.transientBars = transientBars
    }

    var body: some View {
        ZStack {
            switch viewModel.route {
            case .launching, .loadFailed:
                launchBackground
            case .onboarding:
                onboarding().transition(.opacity)
            case .main:
                MainTabsView(mySprint: mySprint, myBuckets: myBuckets)
                    .overlay(alignment: .bottom) { transientBars() }
                    .transition(.opacity)
            }
        }
        .animation(.default, value: viewModel.route)
        .background(DayEvaluationIssueAlertLayer(viewModel: viewModel))
        .alert(
            viewModel.launchAlert?.title ?? "",
            isPresented: launchAlertIsPresented,
            presenting: viewModel.launchAlert
        ) { alert in
            Button(alert.retryTitle) { retry() }
        }
        .task { await viewModel.start() }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            _Concurrency.Task { await viewModel.sceneBecameActive() }
        }
    }

    private var launchBackground: some View {
        Rectangle()
            .fill(.background)
            .ignoresSafeArea()
            .accessibilityHidden(true)
    }

    /// The alert has one button and no Cancel; dismissing it only happens through "Try Again".
    private var launchAlertIsPresented: Binding<Bool> {
        Binding(get: { viewModel.launchAlert != nil }, set: { _ in })
    }

    private func retry() {
        _Concurrency.Task { await viewModel.retryLaunch() }
    }
}

/// The two tabs, My Sprint (home, first) and My Buckets (APP-FLOW 1.1, D-1 A).
/// Each tab's screen owns its NavigationStack.
private struct MainTabsView: View {
    let mySprint: @MainActor () -> AnyView
    let myBuckets: @MainActor () -> AnyView

    var body: some View {
        TabView {
            Tab("My Sprint", systemImage: "checklist") {
                mySprint()
            }
            Tab("My Buckets", systemImage: "folder") {
                myBuckets()
            }
        }
    }
}
