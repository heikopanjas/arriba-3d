import Foundation
import IOKit.hid
import Testing

@testable import ArribaCore

@MainActor
struct DiscoveryTests {
    @Test func selectionAndRemoval() async throws -> Void {
        var registry = HIDRegistry()
        var items: [io_object_t] = [9, 3, 3, 0, 0]
        var callbacks: [IOServiceMatchingCallback] = []
        var context: UnsafeMutableRawPointer?
        registry.next = { _ in items.removeFirst() }
        registry.release = { _ in 0 }
        registry.identify = { service, id in
            id?.pointee = UInt64(service)
            return service == 99 ? -1 : 0
        }
        registry.lookup = { _, _ in 3 }
        registry.register = { _, _, match, callback, pointer, output in
            let criteria = (match as? [String: Any])?[kIOPropertyMatchKey] as? [String: Any]
            #expect(criteria?[kIOHIDVendorIDKey] as? Int == 0x256F)
            #expect(criteria?[kIOHIDProductIDKey] as? Int == 0xC635)
            #expect(criteria?[kIOHIDTransportKey] as? String == "USB")
            #expect(criteria?[kIOHIDPrimaryUsageKey] as? Int == 8)
            #expect(criteria?[kIOHIDPrimaryUsagePageKey] as? Int == 1)
            if let callback { callbacks.append(callback) }
            context = pointer
            output?.pointee = UInt32(callbacks.count)
            return 0
        }
        let stub = HIDStub()
        let session = SpaceMouseSession()
        let discovery = HIDDiscovery(session: session, registry: registry, calls: stub.calls)
        discovery.start()
        #expect(session.selected == 3)
        let deadline = ContinuousClock.now.advanced(by: .seconds(3))
        while session.status == .opening && ContinuousClock.now < deadline {
            await Task.yield()
        }
        #expect(session.status == .connected(model: "SpaceMouse Compact", method: .cable))
        callbacks[0](nil, 1)
        items = [99, 1, 0]
        callbacks[0](context, 1)
        #expect(session.selected == 3)
        items = [3, 0]
        callbacks[1](context, 2)
        #expect(session.selected == 1)
        discovery.stop()
        discovery.stop()
        #expect(session.status == .waiting)
    }

    @Test(arguments: [0, 1, 2, 3])
    func registrationFailures(point: Int) -> Void {
        var registry = HIDRegistry()
        var attempt = 0
        if point == 0 { registry.create = { _ in nil } }
        if point == 1 { registry.source = { _ in nil } }
        registry.register = { _, _, _, _, _, _ in
            attempt += 1
            return attempt == point - 1 ? -1 : 0
        }
        let session = SpaceMouseSession()
        let discovery = HIDDiscovery(session: session, registry: registry, calls: HIDStub().calls)
        discovery.start()
        #expect(session.status == .failed(.unavailable))
        discovery.stop()
    }

    @Test func unrelatedInterfacesAndIdleReceiver() -> Void {
        var registry = HIDRegistry()
        var items: [io_object_t] = []
        registry.register = { _, _, match, _, _, _ in
            let criteria = (match as? [String: Any])?[kIOPropertyMatchKey] as? [String: Any]
            // Simulate a mouse interface and an unpaired receiver with no Compact endpoint.
            let devices = [(0xC635, 2), (0xC652, 8)]
            for (product, usage) in devices where criteria?[kIOHIDProductIDKey] as? Int == product && criteria?[kIOHIDPrimaryUsageKey] as? Int == usage {
                items.append(1)
            }
            items.append(0)
            return 0
        }
        registry.next = { _ in items.removeFirst() }
        registry.identify = { _, _ in
            Issue.record("An unrelated device reached discovery")
            return -1
        }
        registry.release = { _ in 0 }
        let session = SpaceMouseSession()
        let discovery = HIDDiscovery(session: session, registry: registry, calls: HIDStub().calls)
        discovery.start()
        #expect(session.status == .waiting)
        #expect(session.selected == nil)
        discovery.stop()
    }

    @Test func vanishedBeforeOpen() async -> Void {
        var registry = HIDRegistry()
        var items: [io_object_t] = [9, 0, 0]
        registry.register = { _, _, _, _, _, _ in 0 }
        registry.next = { _ in items.removeFirst() }
        registry.release = { _ in 0 }
        registry.identify = { _, id in
            id?.pointee = 9
            return 0
        }
        registry.lookup = { _, _ in 0 }
        let session = SpaceMouseSession()
        let discovery = HIDDiscovery(session: session, registry: registry, calls: HIDStub().calls)
        discovery.start()
        let deadline = ContinuousClock.now.advanced(by: .seconds(3))
        while session.status == .opening && ContinuousClock.now < deadline { await Task.yield() }
        #expect(session.status == .failed(.unavailable))
        discovery.stop()
    }
}
