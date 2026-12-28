import Foundation
import IOKit.hid

/// The device handle stays on the main run loop, including registration and teardown.
@MainActor
struct HIDCalls<Device> {
    let create: (CFAllocator?, io_service_t) -> Device?
    let property: (Device, CFString) -> CFTypeRef?
    let open: (Device, IOOptionBits) -> IOReturn
    let register: (Device, UnsafeMutablePointer<UInt8>, CFIndex, IOHIDReportCallback?, UnsafeMutableRawPointer?) -> Void
    let schedule: (Device, CFRunLoop, CFString) -> Void
    let unschedule: (Device, CFRunLoop, CFString) -> Void
    let close: (Device, IOOptionBits) -> IOReturn

    static var system: HIDCalls<IOHIDDevice> {
        return HIDCalls<IOHIDDevice>(
            create: IOHIDDeviceCreate, property: IOHIDDeviceGetProperty, open: IOHIDDeviceOpen,
            register: IOHIDDeviceRegisterInputReportCallback, schedule: IOHIDDeviceScheduleWithRunLoop,
            unschedule: IOHIDDeviceUnscheduleFromRunLoop, close: IOHIDDeviceClose)
    }
}
