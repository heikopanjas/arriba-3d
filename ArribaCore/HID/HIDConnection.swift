import Foundation
import IOKit.hid

private func receiveCompactReport(
    _ context: UnsafeMutableRawPointer?, _ result: IOReturn, _: UnsafeMutableRawPointer?,
    _: IOHIDReportType, _ id: UInt32, _ pointer: UnsafeMutablePointer<UInt8>, _ length: CFIndex
) -> Void {
    guard let context else { return }
    let queue = Unmanaged<ReportQueue>.fromOpaque(context).takeUnretainedValue()
    // The device is scheduled exclusively on the main run loop. Copy before returning to IOKit.
    guard (0 ... 7).contains(length) == true else { return }
    let bytes = Array(UnsafeBufferPointer(start: pointer, count: length))
    MainActor.assumeIsolated {
        guard result == kIOReturnSuccess else {
            queue.fail(.unavailable)
            return
        }
        if let report = HIDFrame.report(id: id, bytes: bytes) {
            queue.push(report)
        }
    }
}

@MainActor
final class HIDConnection<Device>: SpaceMouseConnection {
    let model = "SpaceMouse Compact"
    let method = ConnectionMethod.cable
    private let queue = ReportQueue(capacity: 256)
    private let calls: HIDCalls<Device>
    private let device: Device
    private let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: 7)
    private var closed = false

    static func open(service: io_service_t, calls: HIDCalls<Device>) -> Result<any SpaceMouseConnection, ConnectionFailure> {
        guard let device = calls.create(nil, service) else { return .failure(.unavailable) }
        guard let maximum = calls.property(device, kIOHIDMaxInputReportSizeKey as CFString), CFEqual(maximum, 7 as NSNumber) == true else { return .failure(.unsupported) }
        switch calls.open(device, 0) {
            case kIOReturnSuccess:
                return .success(Self(device: device, calls: calls))
            case kIOReturnNotPermitted:
                return .failure(.denied)
            case kIOReturnExclusiveAccess:
                return .failure(.busy)
            default:
                return .failure(.unavailable)
        }
    }

    private init(device: Device, calls: HIDCalls<Device>) {
        self.device = device
        self.calls = calls
        calls.register(device, self.buffer, 7, receiveCompactReport, Unmanaged.passUnretained(self.queue).toOpaque())
        calls.schedule(device, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
    }

    func read() async throws(ConnectionFailure) -> InputReport? {
        return try await self.queue.read()
    }

    @MainActor func close() -> Void {
        guard self.closed == false else { return }
        self.closed = true
        self.calls.unschedule(self.device, CFRunLoopGetMain(), CFRunLoopMode.commonModes.rawValue)
        self.calls.register(self.device, self.buffer, 7, nil, nil)
        _ = self.calls.close(self.device, 0)
        self.buffer.deallocate()
        self.queue.finish()
    }
}
