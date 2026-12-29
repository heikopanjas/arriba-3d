import AppKit
import ArribaCore
import Combine

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusSubscription: AnyCancellable?
    private let monitor: MonitorModel
    private(set) lazy var monitorWindow = MonitorWindow(model: self.monitor, retry: self.restart)
    let session: SpaceMouseSession
    private let discovery: HIDDiscovery
    private let restart: @MainActor () -> Void
    private let center = NSWorkspace.shared.notificationCenter

    override convenience init() {
        let session = SpaceMouseSession()
        self.init(session: session, discovery: HIDDiscovery(session: session), enabled: ProcessInfo.processInfo.environment["ARRIBA_SIMULATED"] != "1")
    }

    init(session: SpaceMouseSession, discovery: HIDDiscovery, enabled: Bool) {
        self.monitor = MonitorModel(sample: session.presentation)
        self.session = session
        self.discovery = discovery
        self.restart = {
            if enabled == true {
                discovery.start()
            }
        }
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) -> Void {
        self.statusSubscription = self.session.$status.sink(receiveValue: self.monitor.transition)
        self.center.addObserver(self, selector: #selector(self.sleep), name: NSWorkspace.willSleepNotification, object: nil)
        self.center.addObserver(self, selector: #selector(self.wake), name: NSWorkspace.didWakeNotification, object: nil)
        self.wake()
    }

    func showMonitor() -> Void {
        self.monitorWindow.show()
    }

    @objc func wake() -> Void {
        self.restart()
    }

    @objc func sleep() -> Void {
        self.discovery.stop()
    }

    func applicationWillTerminate(_ notification: Notification) -> Void {
        self.center.removeObserver(self)
        self.monitor.setVisible(false)
        self.sleep()
        self.statusSubscription = nil
    }
}
