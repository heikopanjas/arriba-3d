import ArribaCore
import SwiftUI

@main
struct Arriba3DApp: App {
    var body: some Scene {
        MenuBarExtra("Arriba3D", systemImage: "move.3d") {
            StatusMenu(status: .waiting, application: NSApplication.shared)
        }
    }
}
