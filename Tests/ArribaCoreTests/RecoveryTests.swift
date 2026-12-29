import IOKit.hid
import Testing

@testable import ArribaCore

@MainActor
struct RecoveryTests {
    @Test(arguments: [kIOReturnSuccess, kIOReturnOffline, kIOReturnBadArgument])
    func tenCableReconnections(closeResult: IOReturn) async throws -> Void {
        let session = SpaceMouseSession()
        let stub = HIDStub()
        stub.closeResult = closeResult
        for index in 1 ... 10 {
            weak var previous: HIDConnection<Int>?
            session.update([
                UInt64(index): {
                    let result = HIDConnection.open(service: UInt32(index), calls: stub.calls)
                    previous = try? result.get() as? HIDConnection<Int>
                    return result
                }
            ])
            try await self.wait { session.status.isConnected }
            try #require(previous != nil)
            #expect(stub.callbackActive == true)
            #expect(session.state == SpaceMouseState())
            #expect(session.accepted == 0)
            stub.send([1, UInt8(index), 0, 0, 0, 0, 0])
            stub.send([3, 3, 0])
            try await self.wait { session.accepted == 2 }
            #expect(session.state.translation.x == Int32(index))
            #expect(session.state.pressedButtons == [1, 2])
            let reader = try #require(session.reader)
            session.update([:])
            #expect(session.reader == nil)
            #expect(stub.callbackActive == false)
            #expect(session.state == SpaceMouseState())
            #expect(session.status == .waiting)
            #expect(session.rate.sample() == 0)
            await reader.value
            try await self.wait { previous == nil }
            #expect(stub.actions.suffix(6) == ["open", "register", "schedule", "unschedule", "clear", "close"])
            #expect(stub.actions.count == index * 6)
        }
    }

    private func wait(for condition: () -> Bool) async throws -> Void {
        let deadline = ContinuousClock.now.advanced(by: .seconds(3))
        while condition() == false && ContinuousClock.now < deadline { await Task.yield() }
        try #require(condition() == true)
    }
}
