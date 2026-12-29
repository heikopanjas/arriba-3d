import ArribaCore
import SwiftUI

struct StatusMenu: View {
    @ObservedObject var session: SpaceMouseSession
    let application: any ApplicationTerminating

    let showMonitor: @MainActor () -> Void
    let retry: @MainActor () -> Void

    var body: some View {
        Text(self.session.status.title)
        Button("Show Monitor", action: self.showMonitor)
            .keyboardShortcut("m", modifiers: [.command, .shift])
        Button("Reconnect", action: self.retry)
            .disabled(self.session.status.isConnected == true)
        Divider()
        Button("Quit Arriba3D", action: self.application.quitAction)
            .keyboardShortcut("q")
    }
}
