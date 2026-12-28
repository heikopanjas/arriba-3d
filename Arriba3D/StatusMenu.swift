import ArribaCore
import SwiftUI

struct StatusMenu: View {
    let status: ConnectionStatus
    let application: any ApplicationTerminating

    var body: some View {
        Text(self.status.title)
        Divider()
        Button("Quit Arriba3D", action: self.application.quitAction)
            .keyboardShortcut("q")
    }
}
