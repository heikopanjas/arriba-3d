import AppKit
import Combine

@testable import ArribaCore

/// Run with Tests/Hardware/monitor.sh. Keep raw samples out of diagnostics.
@main
@MainActor
final class MonitorCheck {
    private let mode: String
    private let delegate: AppDelegate
    private let tap: InputTap
    private var observers: Set<AnyCancellable> = []
    private var overflows = 0
    private var lastInput = 0
    private var held = false
    private var hidden = false
    private var invalid = false
    private var woke = false
    private let start = ProcessInfo.processInfo.systemUptime
    private var secondsLeft = 0

    static func main() -> Void {
        let mode = CommandLine.arguments.last ?? ""
        guard ["recovery", "motion", "idle", "hidden", "restart"].contains(mode) else {
            print("Choose recovery, motion, idle, hidden or restart.")
            exit(2)
        }
        let app = NSApplication.shared
        app.setActivationPolicy(.accessory)
        let check = MonitorCheck(mode: mode)
        app.delegate = check.delegate
        DispatchQueue.main.async { check.prepare() }
        withExtendedLifetime(check) { app.run() }
    }

    private init(mode: String) {
        self.mode = mode
        let session = SpaceMouseSession()
        let tap = InputTap(session: session)
        self.tap = tap
        self.delegate = AppDelegate(session: session, discovery: HIDDiscovery(session: session, registry: HIDRegistry(), calls: tap.calls), enabled: true)
    }

    private func prepare() -> Void {
        let model = self.delegate.monitorWindow.model
        if self.mode == "motion" || self.mode == "idle" {
            if model.showsCap(reduceMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion) == false {
                model.toggleCap(reduceMotion: true)
            }
        }
        if self.mode != "hidden" { self.delegate.showMonitor() }
        self.delegate.session.$status.removeDuplicates().sink { [unowned self] status in
            print(status.title, "session", self.tap.opens)
            if status == .failed(.overflow) { self.overflows += 1 }
            if self.tap.measuring == true && status.isConnected == false { self.invalid = true }
        }.store(in: &self.observers)
        model.$frame.sink { [unowned self] frame in
            if frame.status.isConnected == true {
                self.tap.published()
                let pressed = frame.left || frame.right
                if self.mode == "recovery" && self.held == false && pressed == true {
                    print("Held button observed")
                }
                self.held = pressed
            }
            else if self.held == true {
                print("Held removal, monitor neutral", frame == MonitorPresentation(status: .waiting))
                self.held = false
            }
        }.store(in: &self.observers)
        for event in [NSWorkspace.willSleepNotification, NSWorkspace.didWakeNotification] {
            NSWorkspace.shared.notificationCenter.publisher(for: event).sink { [unowned self] notification in
                self.woke = notification.name == NSWorkspace.didWakeNotification
                print("Workspace", notification.name.rawValue)
            }.store(in: &self.observers)
        }
        self.check()
    }

    private func check() -> Void {
        let now = ProcessInfo.processInfo.systemUptime
        let session = self.delegate.session
        let window = self.delegate.monitorWindow
        if self.mode == "recovery" {
            if session.accepted > 0 && self.lastInput != self.tap.opens {
                self.lastInput = self.tap.opens
                print("First input", self.lastInput, "active", self.tap.active)
                if self.lastInput == 3 {
                    window.window.orderOut(nil)
                    window.model.setVisible(false)
                    self.hidden = true
                    print("Monitor hidden for next unplug")
                }
                else if self.hidden == true {
                    self.delegate.showMonitor()
                    self.hidden = false
                    print("Reopened with latest input", window.model.frame == session.presentation())
                }
                if self.woke == true {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 3) { self.finish() }
                    return
                }
            }
        }
        else if self.mode == "restart" {
            if now - self.start >= 4 {
                self.finish()
                return
            }
        }
        else if now - self.start >= 2 {
            let expected = self.mode != "hidden"
            let visible = window.window.occlusionState.contains(.visible)
            if self.invalid == true || session.status.isConnected == false || visible != expected || window.model.running != expected
                || (expected && window.model.showsCap(reduceMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion) == false)
            {
                print("Invalid visibility or connection, discarding run")
                self.invalid = true
                self.finish()
                return
            }
            if self.tap.measuring == false {
                self.tap.measuring = true
                if self.mode == "motion" {
                    print("Ready for continuous motion")
                }
                else {
                    self.tap.begin(at: now, duration: 15)
                }
            }
            if let metrics = self.tap.metrics {
                let remaining = Int(ceil(metrics.start + metrics.duration - now))
                if remaining <= 0 {
                    self.finish()
                    return
                }
                if self.mode == "motion" && remaining != self.secondsLeft {
                    self.secondsLeft = remaining
                    window.window.title = "Arriba3D · Keep moving · \(remaining) s left"
                }
            }
        }
        if now - self.start >= 240 {
            print("Check timed out")
            self.invalid = true
            self.finish()
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { self.check() }
    }

    private func finish() -> Void {
        let session = self.delegate.session
        if let m = self.tap.metrics {
            if m.generation != self.tap.opens || m.missed != 0 || self.overflows != 0 { self.invalid = true }
            print(
                "Accepted", min(session.accepted, m.received) - m.baseline, "rejected", m.rejected, "overflows", self.overflows, "peak outstanding", m.peakOutstanding, "pending",
                max(0, m.received - session.accepted))
            print(
                "Publications", m.displays, "motion samples", m.count, "p95 ms", m.p95.map { String($0) } ?? "n/a", "max per second", m.peakPerSecond, "unmatched", m.missed,
                "longest silence", m.longestSilence)
        }
        print("Exit", self.mode, session.status.title, "opens", self.tap.opens, "peak active", self.tap.peak, "invalid", self.invalid)
        self.observers.removeAll()
        NSApplication.shared.terminate(nil)
    }
}
