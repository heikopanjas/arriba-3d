import CoreGraphics
import simd

/// Orthographic projection of a turned solid. The visible half of each ring
/// runs between its two tangent points, perpendicular to the viewing direction.
struct CapSurface {
    private static let right = simd_normalize(SIMD3<Double>(3, 0, -1))
    private static let toward = simd_normalize(SIMD3<Double>(1, 2.4, 3))
    private static let down = simd_cross(Self.right, Self.toward)
    private let context: CGContext
    private let origin: SIMD3<Double>
    private let normal: SIMD3<Double>
    private let tangent: SIMD3<Double>
    private let front: SIMD3<Double>

    init(_ context: CGContext, origin: SIMD3<Double>, normal: SIMD3<Double>) {
        self.context = context
        self.origin = origin
        self.normal = normal
        self.tangent = simd_normalize(simd_cross(normal, Self.toward))
        self.front = simd_cross(self.tangent, normal)
    }

    static func project(_ point: SIMD3<Double>) -> CGPoint {
        return CGPoint(x: 126 + 54 * simd_dot(point, Self.right), y: 174 + 54 * simd_dot(point, Self.down))
    }

    private func plane(_ height: Double) -> CGAffineTransform {
        let center = Self.project(self.origin + height * self.normal)
        return CGAffineTransform(
            a: 54 * simd_dot(self.tangent, Self.right), b: 54 * simd_dot(self.tangent, Self.down),
            c: 54 * simd_dot(self.front, Self.right), d: 54 * simd_dot(self.front, Self.down),
            tx: center.x, ty: center.y)
    }

    func face(_ height: Double, _ radius: Double, _ finish: CGGradient?) -> Void {
        let path = CGMutablePath()
        path.addEllipse(in: CGRect(x: -radius, y: -radius, width: radius * 2, height: radius * 2), transform: self.plane(height))
        self.paint(path, finish)
    }

    func band(from bottom: Double, radius: Double, to top: Double, rim: Double, _ finish: CGGradient?) -> Void {
        let path = CGMutablePath()
        path.addArc(center: .zero, radius: radius, startAngle: 0, endAngle: .pi, clockwise: false, transform: self.plane(bottom))
        path.addArc(center: .zero, radius: rim, startAngle: .pi, endAngle: 0, clockwise: true, transform: self.plane(top))
        path.closeSubpath()
        self.paint(path, finish)
    }

    private func paint(_ path: CGPath, _ finish: CGGradient?) -> Void {
        self.context.saveGState()
        self.context.addPath(path)
        if let finish {
            let bounds = path.boundingBoxOfPath
            self.context.clip()
            self.context.drawLinearGradient(finish, start: CGPoint(x: bounds.minX, y: bounds.midY), end: CGPoint(x: bounds.maxX, y: bounds.midY), options: [])
        }
        else {
            self.context.setFillColor(gray: 0.055, alpha: 1)
            self.context.fillPath()
        }
        self.context.restoreGState()
    }
}
