import ArribaCore
import SwiftUI

struct AxisRow: View {
    let name: String
    let value: MonitorAxis
    let tint: Color

    var body: some View {
        HStack(spacing: 12) {
            Text(self.name)
                .font(.system(.body, design: .monospaced, weight: .medium))
                .frame(width: 24, alignment: .leading)
            GeometryReader { geometry in
                let half = geometry.size.width / 2
                let travel = half * self.value.travel
                ZStack {
                    Capsule().fill(.primary.opacity(0.09)).frame(height: 8)
                    Rectangle().fill(self.tint)
                        .frame(width: abs(travel), height: 8)
                        .offset(x: travel / 2)
                }
                .clipShape(Capsule())
                .overlay { Rectangle().fill(.secondary).frame(width: 1, height: 16) }
                .frame(height: geometry.size.height)
            }
            .frame(height: 22)
            Text(self.value.text)
                .monospacedDigit()
                .frame(width: 62, alignment: .trailing)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isStaticText)
        .accessibilityLabel(self.name)
        .accessibilityValue(self.value.text)
    }
}
