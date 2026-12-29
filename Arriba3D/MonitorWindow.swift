import SwiftUI

@MainActor
final class MonitorWindow: NSObject, NSWindowDelegate {
    let window: NSWindow
    let model: MonitorModel

    init(model: MonitorModel, retry: @escaping @MainActor () -> Void) {
        self.model = model
        let view = MonitorView(model: model, retry: retry)
        self.window = NSWindow(contentViewController: NSHostingController(rootView: view))
        super.init()
        self.window.title = "Arriba3D Monitor"
        self.window.styleMask = [.titled, .closable, .miniaturizable]
        self.window.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        self.window.isReleasedWhenClosed = false
        self.window.isRestorable = false
        self.window.delegate = self
        self.window.center()
    }

    func show() -> Void {
        NSApplication.shared.activate()
        self.window.deminiaturize(nil)
        self.window.makeKeyAndOrderFront(nil)
        // An accessory app may still be inactive while a menu bar action dismisses.
        self.window.orderFrontRegardless()
        self.model.setVisible(true)
    }

    func windowDidChangeOcclusionState(_ notification: Notification) -> Void {
        self.updateVisibility(self.window.occlusionState)
    }

    func updateVisibility(_ occlusion: NSWindow.OcclusionState) -> Void {
        self.model.setVisible(self.window.isVisible == true && occlusion.contains(.visible) == true)
    }

    func windowWillClose(_ notification: Notification) -> Void {
        self.model.setVisible(false)
    }
}
