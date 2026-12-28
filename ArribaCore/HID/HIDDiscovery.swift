import Foundation
import IOKit.hid

private func changed(_ context: UnsafeMutableRawPointer?, _ iterator: io_iterator_t) -> Void {
    guard let context else { return }
    let discovery = Unmanaged<HIDDiscovery>.fromOpaque(context).takeUnretainedValue()
    MainActor.assumeIsolated {
        discovery.drain(iterator)
    }
}

/// Watches USB Compact interfaces. The owner calls stop before releasing the discovery object.
@MainActor
public final class HIDDiscovery {
    private let session: SpaceMouseSession
    private let registry: HIDRegistry
    private let open: @MainActor (UInt64) -> Result<any SpaceMouseConnection, ConnectionFailure>
    private var port: IONotificationPortRef?
    private var arrivals: io_iterator_t = 0
    private var departures: io_iterator_t = 0
    private var candidates: [UInt64: SpaceMouseSession.Open] = [:]

    /// Use the system registry and a nonexclusive HID connection.
    public convenience init(session: SpaceMouseSession) {
        self.init(session: session, registry: HIDRegistry(), calls: HIDCalls<IOHIDDevice>.system)
    }

    init<Device>(session: SpaceMouseSession, registry: HIDRegistry, calls: HIDCalls<Device>) {
        self.session = session
        self.registry = registry
        self.open = { id in
            let service = registry.lookup(kIOMainPortDefault, IORegistryEntryIDMatching(id))
            guard service != 0 else { return .failure(.unavailable) }
            defer { _ = registry.release(service) }
            return HIDConnection.open(service: service, calls: calls)
        }
    }

    /// Register on the main run loop and drain the existing matches before waiting for arrivals.
    public func start() -> Void {
        self.stop()
        self.port = self.registry.create(kIOMainPortDefault)
        guard let port = self.port, let source = self.registry.source(port) else {
            self.stop()
            self.session.discoveryFailed()
            return
        }
        CFRunLoopAddSource(CFRunLoopGetMain(), source.takeUnretainedValue(), .commonModes)
        let match =
            [
                kIOProviderClassKey: "IOHIDDevice",
                kIOPropertyMatchKey: [
                    kIOHIDVendorIDKey: CompactDeviceDefinition.vendorID,
                    kIOHIDProductIDKey: CompactDeviceDefinition.productID,
                    kIOHIDPrimaryUsagePageKey: CompactDeviceDefinition.usagePage,
                    kIOHIDPrimaryUsageKey: CompactDeviceDefinition.usage,
                    kIOHIDTransportKey: "USB"
                ] as [String: Any]
            ] as CFDictionary
        let context = Unmanaged.passUnretained(self).toOpaque()
        guard self.registry.register(port, kIOFirstMatchNotification, match, changed, context, &self.arrivals) == KERN_SUCCESS,
            self.registry.register(port, kIOTerminatedNotification, match, changed, context, &self.departures) == KERN_SUCCESS
        else {
            self.stop()
            self.session.discoveryFailed()
            return
        }
        self.drain(self.arrivals)
        self.drain(self.departures)
    }

    fileprivate func drain(_ iterator: io_iterator_t) -> Void {
        var service = self.registry.next(iterator)
        while service != 0 {
            var id: UInt64 = 0
            if self.registry.identify(service, &id) == KERN_SUCCESS {
                if iterator == self.arrivals {
                    self.candidates[id] = { [open = self.open, id] in open(id) }
                }
                else {
                    self.candidates.removeValue(forKey: id)
                }
            }
            _ = self.registry.release(service)
            service = self.registry.next(iterator)
        }
        self.session.update(self.candidates)
    }

    /// End notifications and discard the active input session.
    public func stop() -> Void {
        self.session.stop()
        self.candidates.removeAll()
        if self.arrivals != 0 { _ = self.registry.release(self.arrivals) }
        if self.departures != 0 { _ = self.registry.release(self.departures) }
        self.arrivals = 0
        self.departures = 0
        if let port = self.port {
            IONotificationPortDestroy(port)
            self.port = nil
        }
    }
}
