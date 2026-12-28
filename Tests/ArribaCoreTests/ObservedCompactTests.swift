import Testing

@testable import ArribaCore

struct ObservedCompactTests {
    @Test func capturedMovementAndPartialRelease() throws -> Void {
        var decoder = CompactReportDecoder()
        let frames: [[UInt8]] = [
            [1, 35, 0, 236, 254, 102, 0],
            [2, 166, 254, 150, 255, 0, 0],
            [3, 1, 0], [3, 3, 0], [3, 2, 0], [3, 0, 0],
            [1, 0, 0, 0, 0, 0, 0], [2, 0, 0, 0, 0, 0, 0]
        ]
        let buttons: [Set<Int>] = [[], [], [1], [1, 2], [2], [], [], []]
        for (index, bytes) in frames.enumerated() {
            let frame = try #require(HIDFrame.report(id: UInt32(bytes[0]), bytes: bytes))
            let decoded = decoder.decode(frame)
            let snapshot = try #require(decoded)
            #expect(snapshot.translation == (index < 6 ? SIMD3(35, -276, 102) : .zero))
            #expect(snapshot.rotation == ((1 ... 6).contains(index) ? SIMD3(-346, -106, 0) : .zero))
            #expect(snapshot.pressedButtons == buttons[index])
        }
    }
}
