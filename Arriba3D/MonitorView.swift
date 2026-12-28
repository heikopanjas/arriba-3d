import ArribaCore
import SwiftUI

struct MonitorView: View {
    @ObservedObject var model: MonitorModel
    let retry: @MainActor () -> Void

    var body: some View {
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
            }
            .frame(minHeight: 26)
            VStack(spacing: 14) {
                self.axes("Translation", labels: ("X", "Y", "Z"), counts: frame.translation, tint: .blue)
                Divider()
                self.axes("Rotation", labels: ("Rx", "Ry", "Rz"), counts: frame.rotation, tint: .teal)
            }
            .padding(16)
            .background(.background, in: RoundedRectangle(cornerRadius: 12))
            .overlay { RoundedRectangle(cornerRadius: 12).stroke(.quaternary) }
            HStack(spacing: 16) {
                self.button("Left", pressed: frame.left)
                self.button("Right", pressed: frame.right)
                Spacer()
                Text("\(frame.rate, format: .number.precision(.fractionLength(1))) reports/s")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("Reports per second")
                    .accessibilityValue(Text(frame.rate, format: .number.precision(.fractionLength(1))))
            }
            .font(.callout)
        }
        .padding(20)
        .frame(width: 480)
        .fixedSize(horizontal: false, vertical: true)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private func axes(_ title: String, labels: (String, String, String), counts: SIMD3<Int32>, tint: Color) -> some View {
        return VStack(spacing: 8) {
            HStack {
                Text(title).font(.headline)
                Spacer()
                Text("Raw").font(.caption).foregroundStyle(.secondary)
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
            Text(state).foregroundStyle(.secondary).frame(width: 56, alignment: .leading)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(name) button")
        .accessibilityValue(state)
    }
}
