import SwiftUI
import UIKit

extension View {
    /// Calls `action` when the user swipes down a sheet whose interactive dismissal is disabled
    /// (`interactiveDismissDisabled(true)`), so the screen can ask instead of just bouncing back
    /// (APP-FLOW S-05, O-7). Apply it inside the sheet's content.
    func onSheetDismissAttempt(_ action: @escaping @MainActor () -> Void) -> some View {
        background(SheetDismissAttemptReader(action: action).frame(width: 0, height: 0))
    }
}

/// Finds the presentation controller of the sheet it sits in and wraps its delegate, so UIKit's
/// "did attempt to dismiss" callback reaches `action`. Every other delegate call is forwarded to the
/// original (SwiftUI's) delegate unchanged.
private struct SheetDismissAttemptReader: UIViewControllerRepresentable {
    let action: @MainActor () -> Void

    func makeUIViewController(context: Context) -> ReaderController {
        ReaderController()
    }

    func updateUIViewController(_ controller: ReaderController, context: Context) {
        controller.action = action
        controller.install()
    }

    static func dismantleUIViewController(_ controller: ReaderController, coordinator: ()) {
        controller.uninstall()
    }
}

private final class ReaderController: UIViewController {
    var action: @MainActor () -> Void = {}
    private var proxy: DismissAttemptProxy?

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        install()
    }

    /// Wraps the sheet's delegate once; re-wraps if SwiftUI set a new delegate meanwhile.
    func install() {
        guard let controller = sheetPresentationController() else { return }
        if let proxy, controller.delegate === proxy { return }
        let next = DismissAttemptProxy(original: controller.delegate) { [weak self] in self?.action() }
        proxy = next
        controller.delegate = next
    }

    /// Hands the delegate back to the original when this view goes away.
    func uninstall() {
        guard let proxy, let controller = sheetPresentationController(), controller.delegate === proxy else { return }
        controller.delegate = proxy.original
    }

    /// The presentation controller of the presented ancestor. Read only from a presented root, because
    /// `presentationController` on a controller that is not presented would create a new one.
    private func sheetPresentationController() -> UIPresentationController? {
        guard var root = parent ?? hostingController() else { return nil }
        while let parent = root.parent { root = parent }
        guard root.presentingViewController != nil else { return nil }
        return root.presentationController
    }

    /// The first view controller above this one's view in the responder chain.
    private func hostingController() -> UIViewController? {
        var responder = view.superview?.next
        while let current = responder {
            if let controller = current as? UIViewController { return controller }
            responder = current.next
        }
        return nil
    }
}

/// Forwards every delegate call to `original` and adds the dismiss-attempt callback. Not actor
/// isolated, so the Objective-C forwarding overrides can read `original`; its state never changes.
private final class DismissAttemptProxy: NSObject {
    weak let original: (any UIAdaptivePresentationControllerDelegate)?
    private let onAttempt: @MainActor () -> Void

    init(original: (any UIAdaptivePresentationControllerDelegate)?, onAttempt: @escaping @MainActor () -> Void) {
        self.original = original
        self.onAttempt = onAttempt
    }

    override func responds(to selector: Selector!) -> Bool {
        super.responds(to: selector) || (original?.responds(to: selector) ?? false)
    }

    override func forwardingTarget(for selector: Selector!) -> Any? {
        guard let original, original.responds(to: selector) else { return super.forwardingTarget(for: selector) }
        return original
    }
}

extension DismissAttemptProxy: @MainActor UIAdaptivePresentationControllerDelegate {
    @MainActor
    func presentationControllerDidAttemptToDismiss(_ presentationController: UIPresentationController) {
        original?.presentationControllerDidAttemptToDismiss?(presentationController)
        onAttempt()
    }
}
