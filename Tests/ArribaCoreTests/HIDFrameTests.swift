import Testing

@testable import ArribaCore

struct HIDFrameTests {
    @Test(arguments: [UInt32(1), 2, 3])
    func normalizeOnce(id: UInt32) throws -> Void {
        let bytes = [UInt8(id)] + Array(repeating: UInt8(0), count: id == 3 ? 1 : 5)
        let frame = try #require(HIDFrame.report(id: id, bytes: [UInt8(id)] + bytes))
        #expect(frame.id == UInt8(id))
        #expect(frame.payload == bytes)
        #expect(HIDFrame.report(id: id, bytes: bytes) == nil)
        #expect(HIDFrame.report(id: id, bytes: [0] + bytes) == nil)
        #expect(HIDFrame.report(id: id, bytes: []) == nil)
    }

    @Test func unrelatedReports() -> Void {
        #expect(HIDFrame.report(id: 4, bytes: [4, 0]) == nil)
        #expect(HIDFrame.report(id: 257, bytes: [1, 0, 0, 0, 0, 0, 0]) == nil)
    }
}
