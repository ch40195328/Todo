import SwiftUI

/// The app-level overlay: glass toasts stacked above the tab bar (up to three, "2 more") and the
/// offer bar above them. It stays across tab switches, pushes and sheets (APP-FLOW O-1): the bars live
/// in their own window above the app's window (`TransientBarsWindowInstaller`).
struct TransientBarsView: View {
    @State private var viewModel: TransientBarsViewModel

    init(viewModel: TransientBarsViewModel) {
        _viewModel = State(initialValue: viewModel)
    }

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .accessibilityHidden(true)
            .background(TransientBarsWindowInstaller(content: TransientBarsStack(viewModel: viewModel)))
            .task { await viewModel.load() }
            .onChange(of: viewModel.announcement) { _, announcement in
                guard let announcement else { return }
                Self.announce(announcement.text)
            }
    }

    /// High priority, so a screen change at the same moment does not cut it off (APP-FLOW O-1).
    private static func announce(_ text: String) {
        var announcement = AttributedString(text)
        announcement.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(announcement).post()
    }
}
