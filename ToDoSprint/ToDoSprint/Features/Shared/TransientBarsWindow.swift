import SwiftUI
import UIKit

/// Hosts the overlay content in its own passthrough window above the app's window, so toasts and the
/// offer stay above every screen and sheet, across tab switches, pushes and sheet changes (APP-FLOW O-1
/// "Placement"). Touches outside the bars fall through to the app.
struct TransientBarsWindowInstaller<Content: View>: UIViewRepresentable {
    let content: Content

    func makeUIView(context: Context) -> WindowAnchorView {
        WindowAnchorView()
    }

    func updateUIView(_ anchor: WindowAnchorView, context: Context) {
        anchor.setContent(AnyView(content))
    }

    static func dismantleUIView(_ anchor: WindowAnchorView, coordinator: ()) {
        anchor.removeOverlayWindow()
    }
}

/// An invisible view that creates the overlay window once it is in a window scene.
final class WindowAnchorView: UIView {
    private var overlayWindow: PassthroughWindow?
    private var hostingController: UIHostingController<AnyView>?
    private var content = AnyView(EmptyView())

    func setContent(_ content: AnyView) {
        self.content = content
        hostingController?.rootView = content
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard overlayWindow == nil, let scene = window?.windowScene else { return }
        let host = UIHostingController(rootView: content)
        host.view.backgroundColor = .clear
        let overlay = PassthroughWindow(windowScene: scene)
        overlay.windowLevel = .normal + 1
        overlay.backgroundColor = .clear
        overlay.rootViewController = host
        overlay.isHidden = false
        hostingController = host
        overlayWindow = overlay
    }

    func removeOverlayWindow() {
        overlayWindow?.isHidden = true
        overlayWindow = nil
        hostingController = nil
    }
}

/// Lets every touch through except on the hosted bars (and anything they present, such as O-5).
final class PassthroughWindow: UIWindow {
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard let hit = super.hitTest(point, with: event) else { return nil }
        return hit === rootViewController?.view ? nil : hit
    }
}
