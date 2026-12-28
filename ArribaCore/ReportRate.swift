import Foundation

@MainActor
final class ReportRate {
    private let now: () -> TimeInterval
    private var start: TimeInterval
    private var count = 0
    private var rate = 0.0

    init(now: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) {
        self.now = now
        self.start = now()
    }

    func record() -> Void {
        self.count += 1
    }

    func sample() -> Double {
        let instant = self.now()
        let duration = instant - self.start
        if duration >= 1 {
            self.rate = Double(self.count) / duration
            self.count = 0
            self.start = instant
        }
        return self.rate
    }

    func reset() -> Void {
        self.start = self.now()
        self.count = 0
        self.rate = 0
    }
}
