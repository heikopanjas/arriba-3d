import Testing
import simd

@testable import ArribaCore

struct CapPoseTests {
    private let up = SIMD3<Double>(0, 1, 0)
    private let forward = SIMD3<Double>(0, 0, -1)

    @Test func restAndTravel() -> Void {
        let rest = CapPose(translation: .zero, rotation: .zero)
        #expect(rest.offset == .zero)
        #expect(rest.orientation.act(self.up) == self.up)
        #expect(rest.orientation.act(self.forward) == self.forward)
        for sign: Int32 in [-1, 1] {
            let count = sign * 350
            let direction = Double(sign)
            #expect(CapPose(translation: SIMD3(count, 0, 0), rotation: .zero).offset == SIMD3(direction * 0.38, 0, 0))
            #expect(CapPose(translation: SIMD3(0, count, 0), rotation: .zero).offset == SIMD3(0, 0, direction * 0.38))
            #expect(CapPose(translation: SIMD3(0, 0, count), rotation: .zero).offset == SIMD3(0, -direction * 0.24, 0))
        }
    }

    @Test func physicalDirections() -> Void {
        let forward = CapPose(translation: .zero, rotation: SIMD3(-350, 0, 0))
        let left = CapPose(translation: .zero, rotation: SIMD3(0, 350, 0))
        let clockwise = CapPose(translation: .zero, rotation: SIMD3(0, 0, 350))
        #expect(forward.orientation.act(self.up).z < 0)
        #expect(left.orientation.act(self.up).x < 0)
        #expect(clockwise.orientation.act(self.forward).x > 0)
        #expect(abs(forward.orientation.angle - 13 * Double.pi / 180) < 1e-10)
        #expect(abs(clockwise.orientation.angle - Double.pi / 6) < 1e-10)
    }

    @Test func boundedCombinedPose() -> Void {
        let extreme = CapPose(translation: SIMD3(-32768, 32767, 500), rotation: SIMD3(351, -999, 32767))
        let pose = CapPose(translation: SIMD3(-350, 350, 350), rotation: SIMD3(350, -350, 350))
        #expect(extreme == pose)
        let tilt = 13 * Double.pi / 180
        let expected = simd_quatd(angle: -Double.pi / 6, axis: self.up).act(
            simd_quatd(angle: -tilt, axis: SIMD3(0, 0, 1)).act(SIMD3(0, cos(tilt), sin(tilt))))
        #expect(simd_distance(pose.orientation.act(self.up), expected) < 1e-10)
        let held = SpaceMouseState(translation: SIMD3(175, -88, 0), rotation: SIMD3(-175, 0, 90))
        let frame = MonitorPresentation(status: .connected(model: "Compact", method: .cable), state: held, rate: 125)
        let initial = frame.pose
        #expect(initial.offset.x == 0.19)
        for _ in 0 ..< 500 {
            #expect(frame.pose == initial)
        }
        let reset = MonitorPresentation(status: .waiting)
        #expect(reset.pose == CapPose(translation: .zero, rotation: .zero))
    }
}
