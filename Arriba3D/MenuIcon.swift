import ArribaCore
import SwiftUI

struct MenuIcon: View {
    @ObservedObject var session: SpaceMouseSession

    var body: some View {
        Image(self.session.status.iconName)
            .accessibilityLabel("Arriba3D")
            .accessibilityValue(self.session.status.title)
    }
}

extension ConnectionStatus {
    var iconName: String {
        return self.isConnected == true ? "CompactConnected" : "CompactWaiting"
    }
}
