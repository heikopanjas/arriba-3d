import ArribaCore
import CoreGraphics
import simd

/// Rasterize on demand. Rate and button changes can reuse the previous cap image.
@MainActor
final class CapRenderer {
    private static let shell = CapRenderer.gradient([0x151b26, 0x444e5e, 0x252e3d, 0x121925, 0x080c14, 0x283244])
    private static let bevel = CapRenderer.gradient([0x465368, 0x9ca8b8, 0x626e80, 0x344056, 0x1c2533, 0x47546b])
    private static let top = CapRenderer.gradient([0x384352, 0x4c5869, 0x36404e, 0x232c3a])
    private static let alloy = CapRenderer.gradient([0x55606e, 0xeaf0f6, 0xa0abb8, 0x687382, 0x394557, 0xb3bfcc, 0x566373])
    private static let blue = CapRenderer.gradient([0x125db5, 0x57d5ff, 0xa0eeff, 0x37b9ff, 0x2275ee, 0x1052ab])
    private let makeBitmap: (Int) -> CGContext?
    private var lastPose: CapPose?
    private var lastImage: CGImage?

    init(
        makeBitmap: @escaping (Int) -> CGContext? = { edge in
            return CGContext(
                data: nil, width: edge, height: edge, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        }
    ) {
        self.makeBitmap = makeBitmap
    }

    func image(for pose: CapPose, scale: CGFloat) -> CGImage? {
        let edge = Int((252 * scale).rounded())
        if let image = self.lastImage, image.width == edge, pose == self.lastPose { return image }
        guard let context = self.makeBitmap(edge) else { return nil }
        context.translateBy(x: 0, y: CGFloat(edge))
        context.scaleBy(x: scale, y: -scale)
        Self.base(context)
        Self.cap(context, pose)
        self.lastPose = pose
        self.lastImage = context.makeImage()
        return self.lastImage
    }

    private static func gradient(_ colors: [Int]) -> CGGradient? {
        let stops = colors.map { rgb in
            return CGColor(red: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255, blue: CGFloat(rgb & 255) / 255, alpha: 1)
        }
        return CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: stops as CFArray, locations: nil)
    }

    private static func base(_ context: CGContext) -> Void {
        let base = CapSurface(context, origin: .zero, normal: SIMD3(0, 1, 0))
        context.saveGState()
        context.setShadow(offset: CGSize(width: 0, height: -4), blur: 12, color: CGColor(gray: 0, alpha: 0.38))
        base.face(0, 1.42, nil)
        context.restoreGState()
        base.band(from: 0, radius: 1.42, to: 0.06, rim: 1.48, Self.shell)
        base.band(from: 0.06, radius: 1.48, to: 0.26, rim: 1.48, Self.alloy)
        base.band(from: 0.26, radius: 1.48, to: 0.33, rim: 1.41, Self.bevel)
        base.face(0.33, 1.41, Self.top)
        base.face(0.34, 1.29, nil)
        base.face(0.35, 1.18, Self.blue)
        base.face(0.36, 1.11, nil)
        base.band(from: 0.36, radius: 0.54, to: 1.23, rim: 0.38, Self.shell)
    }

    private static func cap(_ context: CGContext, _ pose: CapPose) -> Void {
        let pivot = pose.offset + SIMD3(0, 1.43, 0)
        let cap = CapSurface(context, origin: pivot, normal: pose.orientation.act(SIMD3(0, 1, 0)))
        cap.face(-0.47, 0.82, nil)
        cap.band(from: -0.47, radius: 0.82, to: -0.36, rim: 0.94, Self.shell)
        cap.band(from: -0.36, radius: 0.94, to: -0.32, rim: 0.95, Self.blue)
        cap.band(from: -0.32, radius: 0.95, to: 0.37, rim: 1, Self.shell)
        cap.band(from: 0.37, radius: 1, to: 0.48, rim: 0.99, Self.bevel)
        cap.band(from: 0.48, radius: 0.99, to: 0.59, rim: 0.89, Self.shell)
        cap.face(0.59, 0.89, Self.bevel)
        cap.face(0.60, 0.86, nil)
        cap.face(0.61, 0.81, Self.top)

        // The chevron is attached to the cap, with its tip pointing away at rest.
        let mark = [SIMD3<Double>(-0.32, 0.61, -0.09), SIMD3(0, 0.61, -0.55), SIMD3(0.32, 0.61, -0.09), SIMD3(0, 0.61, -0.25)]
        context.addLines(
            between: mark.map { point in
                return CapSurface.project(pivot + pose.orientation.act(point))
            })
        context.closePath()
        context.setFillColor(gray: 1, alpha: 1)
        context.fillPath()
    }
}
