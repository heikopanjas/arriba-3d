import IOKit.hid
import Testing

@testable import ArribaCore

@MainActor
struct HIDConnectionTests {
    @Test func callbacksAndCleanup() async throws -> Void {
        let stub = HIDStub()
        let connection = try HIDConnection.open(service: 42, calls: stub.calls).get()
        #expect(connection.model == "SpaceMouse Compact")
        #expect(connection.method == .cable)
        stub.send([1], withoutContext: true)
        stub.send([1, 0, 0, 0, 0, 0, 0, 0])
        stub.send([4, 0])
        stub.send([1, 1, 0, 0, 0, 0, 0])
        stub.send([3, 3, 0])
        stub.send([3, 0, 0])
        let first = try await connection.read()
        #expect(first?.payload == [1, 0, 0, 0, 0, 0])
        let second = try await connection.read()
        #expect(second?.payload == [3, 0])
        let third = try await connection.read()
        #expect(third?.payload == [0, 0])
        stub.send([0], code: kIOReturnError)
        await #expect(throws: ConnectionFailure.unavailable) { try await connection.read() }
        connection.close()
        connection.close()
        #expect(stub.actions == ["open", "register", "schedule", "unschedule", "clear", "close"])
    }

    @Test func openFailures() throws -> Void {
        let stub = HIDStub()
        for (code, expected) in [(kIOReturnNotPermitted, ConnectionFailure.denied), (kIOReturnExclusiveAccess, .busy), (kIOReturnError, .unavailable)] {
            stub.result = code
            #expect(throws: expected) { try HIDConnection.open(service: 42, calls: stub.calls).get() }
        }
        stub.missingProperty = true
        #expect(throws: ConnectionFailure.unsupported) { try HIDConnection.open(service: 42, calls: stub.calls).get() }
        stub.missingProperty = false
        stub.capacity = 12
        #expect(throws: ConnectionFailure.unsupported) { try HIDConnection.open(service: 42, calls: stub.calls).get() }
        #expect(throws: ConnectionFailure.unavailable) { try HIDConnection.open(service: 0, calls: stub.calls).get() }
    }
}
