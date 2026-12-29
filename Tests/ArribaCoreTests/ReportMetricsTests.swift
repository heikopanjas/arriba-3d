import Testing

struct ReportMetricsTests {
    @Test func newestReportOnly() -> Void {
        var metrics = ReportMetrics(generation: 2, start: 5, duration: 30, accepted: 40)
        #expect(metrics.p95 == nil)
        metrics.arrival(at: 5.001, valid: false, consumed: 40)
        metrics.arrival(at: 5.002, valid: true, consumed: 40)
        metrics.arrival(at: 5.008, valid: true, consumed: 40)
        metrics.publish(at: 5.009, accepted: 42, generation: 1)
        metrics.publish(at: 5.010, accepted: 42, generation: 2)
        metrics.publish(at: 5.100, accepted: 42, generation: 2)
        metrics.publish(at: 35, accepted: 43, generation: 2)
        #expect(metrics.peakOutstanding == 2)
        #expect(metrics.rejected == 1)
        #expect(metrics.displays == 2)
        #expect(metrics.count == 1)
        #expect(abs((metrics.p95 ?? 0) - 2) < 0.0001)
    }

    @Test func percentileAndWindow() -> Void {
        var metrics = ReportMetrics(generation: 1, start: 0, duration: 30, accepted: 0)
        for i in 1 ... 1000 {
            let time = Double(i) * 0.02
            metrics.arrival(at: time, valid: true, consumed: i - 1)
            metrics.publish(at: time + (i.isMultiple(of: 20) ? 0.015 : 0.005), accepted: i, generation: 1)
        }
        #expect(metrics.missed == 0)
        #expect(metrics.count == 1000)
        #expect(metrics.peakPerSecond <= 51)
        #expect(metrics.longestSilence == 10)
        #expect(abs((metrics.p95 ?? 0) - 5) < 0.0001)
    }
}
