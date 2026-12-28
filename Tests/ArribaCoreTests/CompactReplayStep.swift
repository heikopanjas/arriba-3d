@testable import ArribaCore

/// Synthetic reports from the specification. Each row describes the entire resulting state.
struct CompactReplayStep: Sendable {
    let report: InputReport
    let expected: SpaceMouseState
    let accepted: Bool

    static let steps: [Self] = {
        let translation = SIMD3<Int32>(1, -1, 350)
        let rotation = SIMD3<Int32>(-350, 0, 2)
        return [
            Self(
                report: InputReport(id: 1, payload: [1, 0, 255, 255, 94, 1]),
                expected: SpaceMouseState(translation: translation), accepted: true
            ),
            Self(
                report: InputReport(id: 2, payload: [162, 254, 0, 0, 2, 0]),
                expected: SpaceMouseState(translation: translation, rotation: rotation), accepted: true
            ),
            Self(
                report: InputReport(id: 3, payload: [3, 0]),
                expected: SpaceMouseState(translation: translation, rotation: rotation, pressedButtons: [1, 2]), accepted: true
            ),
            Self(
                report: InputReport(id: 3, payload: [2, 0]),
                expected: SpaceMouseState(translation: translation, rotation: rotation, pressedButtons: [2]), accepted: true
            ),
            Self(
                report: InputReport(id: 1, payload: [0, 0]),
                expected: SpaceMouseState(translation: translation, rotation: rotation, pressedButtons: [2]), accepted: false
            ),
            Self(
                report: InputReport(id: 3, payload: [0, 0]),
                expected: SpaceMouseState(translation: translation, rotation: rotation), accepted: true
            )
        ]
    }()
}
