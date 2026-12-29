import AppKit
import IOKit.hid
import Testing

@testable import Arriba3D
@testable import ArribaCore

@MainActor
struct MenuIconTests {
    @Test func templates() throws -> Void {
        let waiting = try #require(NSImage(named: ConnectionStatus.waiting.iconName))
        let connected = try #require(NSImage(named: ConnectionStatus.connected(model: "Compact", method: .cable).iconName))
        #expect(waiting !== connected)
        for icon in [waiting, connected] {
            #expect(icon.isTemplate == true)
            #expect(icon.size == NSSize(width: 18, height: 18))
        }
    }

    @Test func startupFailureIsShown() -> Void {
        var registry = HIDRegistry()
        registry.create = { _ in nil }
        let session = SpaceMouseSession()
        let discovery = HIDDiscovery(session: session, registry: registry, calls: HIDCalls<IOHIDDevice>.system)
        let delegate = AppDelegate(session: session, discovery: discovery, enabled: true)
        delegate.applicationDidFinishLaunching(Notification(name: NSApplication.didFinishLaunchingNotification))
        #expect(delegate.session.status == .failed(.unavailable))
        delegate.sleep()
        #expect(delegate.session.status == .waiting)
        delegate.applicationWillTerminate(Notification(name: NSApplication.willTerminateNotification))
    }

    @Test func lifecycle() -> Void {
        let delegate = AppDelegate()
        let event = Notification(name: NSApplication.didFinishLaunchingNotification)
        delegate.applicationDidFinishLaunching(event)
        delegate.sleep()
        delegate.wake()
        delegate.applicationWillTerminate(event)
        #expect(delegate.session.status == .waiting)
    }
}
