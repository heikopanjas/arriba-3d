import ArribaCore
import SwiftUI

struct CapView: View {
    let pose: CapPose
    let renderer: CapRenderer
    @Environment(\.displayScale) private var scale

    var body: some View {
        Group {
            if let image = self.renderer.image(for: self.pose, scale: self.scale) {
                Image(decorative: image, scale: self.scale)
                    .accessibilityHidden(true)
            }
            else {
                Label("3D view unavailable", systemImage: "cube")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: 252, height: 252)
        .frame(maxHeight: .infinity)
        .background(RadialGradient(colors: [.gray.opacity(0.4), .gray.opacity(0.06)], center: .center, startRadius: 16, endRadius: 165), in: RoundedRectangle(cornerRadius: 12))
        .background(.background, in: RoundedRectangle(cornerRadius: 12))
        .overlay { RoundedRectangle(cornerRadius: 12).stroke(.quaternary) }
    }
}
