import Foundation

/// A single, bounded measurement interval. The session's accepted count is
/// the sequence number, including repeats. Never retain report payloads.
struct ReportMetrics {
    let generation: Int
    let start: TimeInterval
    let duration: TimeInterval
    private var arrivals = Array(repeating: -Double.infinity, count: 512)
    private var published: Int
    private var previous: TimeInterval?
    private var updates: [TimeInterval] = []
    private var latencies: [Double] = []
    private(set) var received: Int
    private(set) var rejected = 0
    private(set) var peakOutstanding = 0
    private var maximumGap: TimeInterval = 0
    private(set) var missed = 0
    private(set) var displays = 0
    let baseline: Int

    init(generation: Int, start: TimeInterval, duration: TimeInterval, accepted: Int) {
        self.generation = generation
        self.start = start
        self.duration = duration
        self.baseline = accepted
        self.received = accepted
        self.published = accepted
    }

    mutating func arrival(at time: TimeInterval, valid: Bool, consumed: Int) -> Void {
        guard time >= self.start, time < self.start + self.duration else { return }
        guard valid == true else {
            self.rejected += 1
            return
        }
        self.received += 1
        self.maximumGap = max(self.maximumGap, time - (self.previous ?? self.start))
        self.previous = time
        self.peakOutstanding = max(self.peakOutstanding, self.received - consumed)
        self.arrivals[self.received % self.arrivals.count] = time
    }

    mutating func publish(at time: TimeInterval, accepted: Int, generation: Int) -> Void {
        guard generation == self.generation, time >= self.start, time < self.start + self.duration else { return }
        self.displays += 1
        guard accepted > self.published else { return }
        self.published = accepted
        guard accepted <= self.received, self.received - accepted < self.arrivals.count else {
            self.missed += 1
            return
        }
        self.latencies.append((time - self.arrivals[accepted % self.arrivals.count]) * 1000)
        self.updates.append(time)
    }

    var longestSilence: TimeInterval {
        return max(self.maximumGap, self.start + self.duration - (self.previous ?? self.start))
    }

    var count: Int { return self.latencies.count }

    var p95: Double? {
        guard self.latencies.isEmpty == false else { return nil }
        return self.latencies.sorted()[(self.count * 95 - 1) / 100]
    }

    var peakPerSecond: Int {
        var first = 0
        var peak = 0
        for (index, time) in self.updates.enumerated() {
            while time - self.updates[first] >= 1 { first += 1 }
            peak = max(peak, index - first + 1)
        }
        return peak
    }
}
