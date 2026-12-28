import ArribaCore
import SwiftUI

@main
struct Arriba3DApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra("Arriba3D", image: self.delegate.status.iconName) {
            StatusMenu(status: self.delegate.status, application: NSApplication.shared, showMonitor: self.delegate.showMonitor, retry: self.delegate.wake)
        }
    }
}

extension ConnectionStatus {
    var iconName: String {
        return self.isConnected == true ? "CompactConnected" : "CompactWaiting"
    }
}
