import ArribaCore
import SwiftUI

struct StatusMenu: View {
    let status: ConnectionStatus
    let application: any ApplicationTerminating

    let showMonitor: @MainActor () -> Void
    let retry: @MainActor () -> Void

    var body: some View {
        Text(self.status.title)
        Button("Show Monitor", action: self.showMonitor)
            .keyboardShortcut("m", modifiers: [.command, .shift])
        Button("Reconnect", action: self.retry)
            .disabled(self.status.isConnected == true)
        Divider()
        Button("Quit Arriba3D", action: self.application.quitAction)
            .keyboardShortcut("q")
    }
}
