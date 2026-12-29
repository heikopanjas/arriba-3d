import ArribaCore
import SwiftUI

@main
struct Arriba3DApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate

    var body: some Scene {
        MenuBarExtra {
            StatusMenu(session: self.delegate.session, application: NSApplication.shared, showMonitor: self.delegate.showMonitor, retry: self.delegate.wake)
        } label: {
            MenuIcon(session: self.delegate.session)
        }
    }
}

extension ConnectionStatus {
    var iconName: String {
        return self.isConnected == true ? "CompactConnected" : "CompactWaiting"
    }
}
