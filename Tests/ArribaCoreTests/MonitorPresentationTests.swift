import Testing

@testable import ArribaCore

struct MonitorPresentationTests {
    @Test func rawCountsAndTravel() -> Void {
        for (raw, text, travel) in [(Int32(-32768), "-32768", -1.0), (-175, "-175", -0.5), (0, "0", 0), (1, "+1", 1.0 / 350), (350, "+350", 1), (32767, "+32767", 1)] {
            let axis = MonitorAxis(raw)
            #expect(axis.text == text)
            #expect(axis.travel == travel)
        }
    }

    @Test(arguments: CompactDeviceDefinition.buttonStates)
    func connected(buttons: Set<Int>) -> Void {
        let state = SpaceMouseState(translation: SIMD3(-1, 2, -3), rotation: SIMD3(4, -5, 6), pressedButtons: buttons)
        let frame = MonitorPresentation(status: .connected(model: "SpaceMouse Compact", method: .cable), state: state, rate: 83.75)
        #expect(frame.status.title == "SpaceMouse Compact · USB · Connected")
        #expect(frame.translation == state.translation)
        #expect(frame.rotation == state.rotation)
        #expect(frame.left == buttons.contains(1))
        #expect(frame.right == buttons.contains(2))
        #expect(frame.rate == 83.75)
    }

    @Test(arguments: [ConnectionStatus.waiting, .opening, .failed(.overflow)])
    func lossClearsAllFields(status: ConnectionStatus) -> Void {
        let held = SpaceMouseState(translation: SIMD3(1, 2, 3), rotation: SIMD3(4, 5, 6), pressedButtons: [1, 2])
        let frame = MonitorPresentation(status: status, state: held, rate: 10)
        #expect(frame == MonitorPresentation(status: status))
        #expect(frame.translation == .zero)
        #expect(frame.rotation == .zero)
        #expect(frame.left == false)
        #expect(frame.right == false)
        #expect(frame.rate == 0)
    }
}
