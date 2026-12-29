import ArribaCore
import SwiftUI

struct MonitorView: View {
    @ObservedObject var model: MonitorModel
    var renderer = CapRenderer()
    var motionOverride: Bool?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let retry: @MainActor () -> Void

    func toggleCap() -> Void {
        self.model.toggleCap(reduceMotion: self.motionOverride ?? self.reduceMotion)
    }

    var body: some View {
        let show = self.model.showsCap(reduceMotion: self.motionOverride ?? self.reduceMotion)
        let frame = self.model.frame
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 10) {
                Image(frame.status.iconName)
                    .accessibilityHidden(true)
                Text(frame.status.title)
                    .font(.headline)
                    .accessibilityLabel("Connection")
                    .accessibilityValue(frame.status.title)
                Spacer()
                if frame.status.isConnected == false {
                    Button("Reconnect", action: self.retry)
                }
                Button(show == true ? "Hide 3D" : "Show 3D", action: self.toggleCap)
                    .keyboardShortcut("3", modifiers: .command)
            }
            .frame(minHeight: 26)
            HStack(spacing: 16) {
                VStack(spacing: 14) {
                    self.axes("Translation", labels: ("X", "Y", "Z"), counts: frame.translation, tint: .blue)
                    Divider()
                    self.axes("Rotation", labels: ("Rx", "Ry", "Rz"), counts: frame.rotation, tint: Color(red: 0.02, green: 0.52, blue: 0.52))
                }
                .padding(16)
                .background(.background, in: RoundedRectangle(cornerRadius: 12))
                .overlay { RoundedRectangle(cornerRadius: 12).stroke(.quaternary) }
                .frame(width: 440)
                if show == true {
                    CapView(pose: frame.pose, renderer: self.renderer)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 16) {
                self.button("Left", pressed: frame.left)
                self.button("Right", pressed: frame.right)
                Spacer()
                Text("\(frame.rate, format: .number.precision(.fractionLength(1))) reports/s")
                    .monospacedDigit()
                    .foregroundStyle(.primary.opacity(0.78))
                    .accessibilityLabel("Reports per second")
                    .accessibilityValue(Text(frame.rate, format: .number.precision(.fractionLength(1))))
            }
            .font(.callout)
        }
        .padding(20)
        .frame(width: show == true ? 748 : 480)
        .fixedSize(horizontal: false, vertical: true)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private func axes(_ title: String, labels: (String, String, String), counts: SIMD3<Int32>, tint: Color) -> some View {
        return VStack(spacing: 8) {
            HStack {
                Text(title).font(.headline)
                Spacer()
                Text("Raw").font(.caption).foregroundStyle(.primary.opacity(0.78))
            }
            AxisRow(name: labels.0, value: MonitorAxis(counts.x), tint: tint)
            AxisRow(name: labels.1, value: MonitorAxis(counts.y), tint: tint)
            AxisRow(name: labels.2, value: MonitorAxis(counts.z), tint: tint)
        }
    }

    private func button(_ name: String, pressed: Bool) -> some View {
        let state = pressed == true ? "Pressed" : "Released"
        return HStack(spacing: 5) {
            Image(systemName: pressed == true ? "circle.inset.filled" : "circle")
                .foregroundStyle(pressed == true ? Color.accentColor : Color.secondary)
            Text(name).fontWeight(.medium)
            Text(state).foregroundStyle(.primary.opacity(0.78)).frame(width: 56, alignment: .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isStaticText)
        .accessibilityLabel("\(name) button")
        .accessibilityValue(state)
    }
}
