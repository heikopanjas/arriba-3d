import Foundation
import IOKit.hid

let manager = IOHIDManagerCreate(nil, 0)
let match: [String: Int] = [
    kIOHIDVendorIDKey: CompactDeviceDefinition.vendorID,
    kIOHIDProductIDKey: CompactDeviceDefinition.productID,
    kIOHIDPrimaryUsagePageKey: CompactDeviceDefinition.usagePage,
    kIOHIDPrimaryUsageKey: CompactDeviceDefinition.usage
]
IOHIDManagerSetDeviceMatching(manager, match as CFDictionary)
guard let devices = IOHIDManagerCopyDevices(manager) as? Set<IOHIDDevice>, devices.count == 1, let device = devices.first else {
    print("Connect exactly one Compact for this check.")
    exit(1)
}
let result = IOHIDDeviceOpen(device, 0)
guard result == kIOReturnSuccess else {
    print("Open failed", String(format: "%08x", result))
    exit(1)
}
let capture = Capture()
let buffer = UnsafeMutablePointer<UInt8>.allocate(capacity: 7)
IOHIDDeviceRegisterInputReportCallback(
    device, buffer, 7,
    { context, code, _, _, id, pointer, count in
        guard code == kIOReturnSuccess, let context, (0 ... 7).contains(count) else { return }
        Unmanaged<Capture>.fromOpaque(context).takeUnretainedValue().observe(id: id, bytes: Array(UnsafeBufferPointer(start: pointer, count: count)))
    }, Unmanaged.passUnretained(capture).toOpaque())
IOHIDDeviceScheduleWithRunLoop(device, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
print("Ready. Reading only the Compact. Automatic stop after 180 seconds.")
CFRunLoopRunInMode(.defaultMode, 180, false)
IOHIDDeviceUnscheduleFromRunLoop(device, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
IOHIDDeviceRegisterInputReportCallback(device, buffer, 7, nil, nil)
IOHIDDeviceClose(device, 0)
buffer.deallocate()
capture.finish()
