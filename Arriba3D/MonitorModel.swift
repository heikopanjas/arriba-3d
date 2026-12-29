import ArribaCore
import Combine
import Foundation

@MainActor
final class MonitorModel: NSObject, ObservableObject {
    @Published private(set) var frame = MonitorPresentation(status: .waiting)
    @Published private var capOverride: Bool?
    private let sample: () -> MonitorPresentation
    private let now: () -> TimeInterval
    private var nextSample: TimeInterval = 0
    private var timer: Timer?
    private var visible = false
    private static let interval = 1.0 / 60

    var running: Bool {
        return self.timer != nil
    }

    init(now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }, sample: @escaping () -> MonitorPresentation) {
        self.now = now
        self.sample = sample
    }

    func showsCap(reduceMotion: Bool) -> Bool {
        return self.capOverride ?? (reduceMotion == false)
    }

    func toggleCap(reduceMotion: Bool) -> Void {
        self.capOverride = self.showsCap(reduceMotion: reduceMotion) == false
    }

    func transition(_ status: ConnectionStatus) -> Void {
        // Published sends status before the session setter returns. Read motion on the next tick.
        self.frame = MonitorPresentation(status: status)
        self.updateTimer()
    }

    func setVisible(_ visible: Bool) -> Void {
        guard self.visible != visible else { return }
        self.visible = visible
        self.updateTimer()
        self.tick()
    }

    private func updateTimer() -> Void {
        if let timer = self.timer {
            timer.invalidate()
            self.timer = nil
        }
        guard self.visible == true, self.frame.status.isConnected == true else { return }
        self.nextSample = 0
        let timer = Timer(timeInterval: Self.interval, target: self, selector: #selector(self.tick), userInfo: nil, repeats: true)
        self.timer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    @objc func tick() -> Void {
        guard self.running == true else { return }
        let instant = self.now()
        guard instant >= self.nextSample else { return }
        self.nextSample = instant + Self.interval
        let current = self.sample()
        if current != self.frame {
            self.frame = current
        }
    }
}
