import AppKit
import ArribaCore
import Combine

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, ObservableObject {
    @Published private(set) var status = ConnectionStatus.waiting
    private let session: SpaceMouseSession
    private let discovery: HIDDiscovery
    private let enabled: Bool
    private let center = NSWorkspace.shared.notificationCenter

    override convenience init() {
        let session = SpaceMouseSession()
        self.init(session: session, discovery: HIDDiscovery(session: session), enabled: ProcessInfo.processInfo.environment["ARRIBA_SIMULATED"] != "1")
    }

    init(session: SpaceMouseSession, discovery: HIDDiscovery, enabled: Bool) {
        self.session = session
        self.discovery = discovery
        self.enabled = enabled
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) -> Void {
        self.session.$status.assign(to: &self.$status)
        self.center.addObserver(self, selector: #selector(self.sleep), name: NSWorkspace.willSleepNotification, object: nil)
        self.center.addObserver(self, selector: #selector(self.wake), name: NSWorkspace.didWakeNotification, object: nil)
        self.wake()
    }

    @objc func wake() -> Void {
        if self.enabled == true {
            self.discovery.start()
        }
    }

    @objc func sleep() -> Void {
        self.discovery.stop()
    }

    func applicationWillTerminate(_ notification: Notification) -> Void {
        self.center.removeObserver(self)
        self.sleep()
    }
}
