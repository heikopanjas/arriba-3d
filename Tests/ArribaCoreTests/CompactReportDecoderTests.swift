import Testing

@testable import ArribaCore

struct CompactReportDecoderTests {
    @Test(arguments: CompactReplayStep.steps.indices)
    func workedExampleStep(index: Int) -> Void {
        var decoder = CompactReportDecoder()
        let step = CompactReplayStep.steps[index]
        for prior in CompactReplayStep.steps.prefix(index) {
            _ = decoder.decode(prior.report)
        }
        let result = decoder.decode(step.report)
        #expect(result == (step.accepted == true ? step.expected : nil))
        #expect(decoder.state == step.expected)
    }

    @Test func sequentialReplay() -> Void {
        var decoder = CompactReportDecoder()
        var accepted = 0
        for step in CompactReplayStep.steps {
            if let snapshot = decoder.decode(step.report) {
                accepted += 1
                #expect(snapshot == step.expected)
            }
            #expect(decoder.state == step.expected)
        }
        #expect(accepted == 5)
    }

    @Test(arguments: [UInt8(1), 2], [Int16.min, -350, -1, 0, 1, 350, Int16.max])
    func signedAxes(id: UInt8, value: Int16) -> Void {
        let pair = [UInt8(truncatingIfNeeded: value), UInt8(truncatingIfNeeded: value >> 8)]
        let report = InputReport(id: id, payload: pair + pair + pair)
        let axes = SIMD3<Int32>(repeating: Int32(value))
        let expected = id == 1 ? SpaceMouseState(translation: axes) : SpaceMouseState(rotation: axes)
        var decoder = CompactReportDecoder()
        let first = decoder.decode(report)
        let repeated = decoder.decode(report)
        #expect(first == expected)
        #expect(repeated == expected)
    }

    @Test(arguments: [UInt8(0), 1, 2, 3], [UInt8(0), 255])
    func buttonBits(bits: UInt8, padding: UInt8) -> Void {
        let masks: [Set<Int>] = [[], [1], [2], [1, 2]]
        var decoder = CompactReportDecoder()
        let payload = [bits | (padding & 0xFC), padding]
        let result = decoder.decode(InputReport(id: 3, payload: payload))
        #expect(result == SpaceMouseState(pressedButtons: masks[Int(bits)]))
    }

    @Test(arguments: [UInt8(0), 1, 2, 3, 4, 255])
    func invalidReportsPreserveState(id: UInt8) -> Void {
        var decoder = CompactReportDecoder()
        for step in CompactReplayStep.steps.prefix(3) {
            _ = decoder.decode(step.report)
        }
        let previous = decoder.state
        let validSizes: [UInt8: Int] = [1: 6, 2: 6, 3: 2]
        for size in 0 ... 8 where validSizes[id] != size {
            let input = InputReport(id: id, payload: Array(repeating: 0, count: size))
            let result = decoder.decode(input)
            #expect(result == nil)
            #expect(decoder.state == previous)
        }
    }

    @Test func independentSessionsAndRelease() -> Void {
        var first = CompactReportDecoder()
        var second = CompactReportDecoder()
        for step in CompactReplayStep.steps.prefix(3) {
            _ = first.decode(step.report)
        }
        #expect(second.state == SpaceMouseState())
        _ = second.decode(InputReport(id: 3, payload: [1, 0]))
        for id: UInt8 in [2, 1] {
            _ = first.decode(InputReport(id: id, payload: [0, 0, 0, 0, 0, 0]))
        }
        #expect(first.state == SpaceMouseState(pressedButtons: [1, 2]))
        _ = first.decode(InputReport(id: 3, payload: [0, 0]))
        #expect(first.state == SpaceMouseState())
        #expect(second.state == SpaceMouseState(pressedButtons: [1]))
    }
}
