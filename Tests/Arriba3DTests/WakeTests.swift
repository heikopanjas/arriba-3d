import AppKit
import IOKit.hid
import Testing

@testable import Arriba3D
@testable import ArribaCore

@MainActor
struct WakeTests {
    @Test func sleepReleasesAndWakeRescans() async throws -> Void {
        var registry = HIDRegistry()
        var items: [io_object_t] = [3, 0, 0, 7, 0, 0]
        registry.register = { _, _, _, _, _, _ in 0 }
        registry.next = { _ in items.removeFirst() }
        registry.identify = { service, id in
            id?.pointee = UInt64(service)
            return 0
        }
        registry.lookup = { _, _ in 1 }
        registry.release = { _ in 0 }
        let stub = HIDStub()
        let session = SpaceMouseSession()
        let discovery = HIDDiscovery(session: session, registry: registry, calls: stub.calls)
        let delegate = AppDelegate(session: session, discovery: discovery, enabled: true)
        let event = Notification(name: NSApplication.didFinishLaunchingNotification)
        delegate.applicationDidFinishLaunching(event)
        try await self.wait { session.status.isConnected }
        #expect(session.selected == 3)
        stub.send([3, 1, 0])
        try await self.wait { session.accepted == 1 }
        let first = try #require(session.reader)
        delegate.sleep()
        #expect(session.presentation() == MonitorPresentation(status: .waiting))
        delegate.wake()
        await first.value
        try await self.wait { session.status.isConnected }
        #expect(session.selected == 7)
        #expect(session.presentation().left == false)
        stub.send([1, 23, 0, 0, 0, 0, 0])
        try await self.wait { session.accepted == 1 }
        #expect(session.presentation().translation.x == 23)
        let second = try #require(session.reader)
        delegate.applicationWillTerminate(event)
        await second.value
        #expect(session.reader == nil)
        #expect(stub.actions.filter { $0 == "close" }.count == 2)
        #expect(items.isEmpty)
    }

    private func wait(for condition: () -> Bool) async throws -> Void {
        let deadline = ContinuousClock.now.advanced(by: .seconds(3))
        while condition() == false && ContinuousClock.now < deadline { await Task.yield() }
        try #require(condition() == true)
    }
}
