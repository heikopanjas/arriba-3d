import Foundation
import IOKit.hid

@testable import ArribaCore

private func timedReport(
    _ context: UnsafeMutableRawPointer?, _ result: IOReturn, _ sender: UnsafeMutableRawPointer?,
    _ type: IOHIDReportType, _ id: UInt32, _ pointer: UnsafeMutablePointer<UInt8>, _ length: CFIndex
) -> Void {
    let now = ProcessInfo.processInfo.systemUptime
    guard let context else { return }
    let relay = Unmanaged<ReportRelay>.fromOpaque(context).takeUnretainedValue()
    relay.callback(relay.context, result, sender, type, id, pointer, length)
    let tap = relay.tap
    let valid =
        result == kIOReturnSuccess && (0 ... 7).contains(length)
        && HIDFrame.report(id: id, bytes: Array(UnsafeBufferPointer(start: pointer, count: length))) != nil
    MainActor.assumeIsolated {
        guard tap.measuring == true else { return }
        tap.arrival(at: now, valid: valid)
    }
}

/// Wrap registration only in the opt-in check. The real callback still copies,
/// queues and decodes each report on the production run loop.
@MainActor
final class InputTap {
    private let session: SpaceMouseSession
    private var relay: ReportRelay?
    private(set) var opens = 0
    private(set) var closes = 0
    private(set) var active = 0
    private(set) var peak = 0
    private(set) var metrics: ReportMetrics?
    var measuring = false

    init(session: SpaceMouseSession) {
        self.session = session
    }

    var calls: HIDCalls<IOHIDDevice> {
        let system = HIDCalls<IOHIDDevice>.system
        return HIDCalls(
            create: system.create, property: system.property, open: system.open,
            register: { device, pointer, size, callback, context in
                if let callback {
                    let relay = ReportRelay(callback: callback, context: context, tap: self)
                    self.relay = relay
                    self.opens += 1
                    self.active += 1
                    self.peak = max(self.peak, self.active)
                    system.register(device, pointer, size, timedReport, Unmanaged.passUnretained(relay).toOpaque())
                }
                else {
                    system.register(device, pointer, size, nil, nil)
                    self.relay = nil
                }
            },
            schedule: system.schedule, unschedule: system.unschedule,
            close: { device, options in
                let result = system.close(device, options)
                self.active -= 1
                self.closes += 1
                print("Closed", self.closes, "remaining", self.active, "result", result)
                return result
            })
    }

    func begin(at time: TimeInterval, duration: TimeInterval) -> Void {
        self.metrics = ReportMetrics(generation: self.opens, start: time, duration: duration, accepted: self.session.accepted)
        print("Measuring", duration, "seconds, session", self.opens)
    }

    func arrival(at time: TimeInterval, valid: Bool) -> Void {
        if self.metrics == nil && valid == true { self.begin(at: time, duration: 30) }
        self.metrics?.arrival(at: time, valid: valid, consumed: self.session.accepted)
    }

    func published() -> Void {
        self.metrics?.publish(at: ProcessInfo.processInfo.systemUptime, accepted: self.session.accepted, generation: self.opens)
    }
}
