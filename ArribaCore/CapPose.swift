import simd

/// Absolute pose in a right-handed world. X points right, Y up and Z toward the operator.
public struct CapPose: Equatable, Sendable {
    /// Displacement of the pivot in cap radii.
    public let offset: SIMD3<Double>
    /// Rotate about fixed X, then Z, then Y axes before applying the displacement.
    public let orientation: simd_quatd

    init(translation: SIMD3<Int32>, rotation: SIMD3<Int32>) {
        self.offset = SIMD3(
            MonitorAxis.fraction(translation.x) * 0.38,
            -MonitorAxis.fraction(translation.z) * 0.24,
            MonitorAxis.fraction(translation.y) * 0.38)
        let tilt = 13 * Double.pi / 180
        let pitch = simd_quatd(angle: MonitorAxis.fraction(rotation.x) * tilt, axis: SIMD3(1, 0, 0))
        let roll = simd_quatd(angle: MonitorAxis.fraction(rotation.y) * tilt, axis: SIMD3(0, 0, 1))
        let twist = simd_quatd(angle: -MonitorAxis.fraction(rotation.z) * .pi / 6, axis: SIMD3(0, 1, 0))
        self.orientation = twist * roll * pitch
    }
}

extension MonitorPresentation {
    /// Derive the cap and the numeric controls from the same raw sample.
    public var pose: CapPose {
        return CapPose(translation: self.translation, rotation: self.rotation)
    }
}
