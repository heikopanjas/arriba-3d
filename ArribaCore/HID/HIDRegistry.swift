import Foundation
import IOKit.hid

/// Called synchronously by the main-run-loop discovery owner.
@MainActor
struct HIDRegistry {
    var create: (mach_port_t) -> IONotificationPortRef? = IONotificationPortCreate
    var source: (IONotificationPortRef?) -> Unmanaged<CFRunLoopSource>? = IONotificationPortGetRunLoopSource
    var register:
        (IONotificationPortRef?, UnsafePointer<CChar>?, CFDictionary?, IOServiceMatchingCallback?, UnsafeMutableRawPointer?, UnsafeMutablePointer<io_iterator_t>?) -> kern_return_t =
            IOServiceAddMatchingNotification
    var next: (io_iterator_t) -> io_object_t = IOIteratorNext
    var identify: (io_registry_entry_t, UnsafeMutablePointer<UInt64>?) -> kern_return_t = IORegistryEntryGetRegistryEntryID
    var lookup: (mach_port_t, CFDictionary?) -> io_service_t = IOServiceGetMatchingService
    var release: (io_object_t) -> kern_return_t = IOObjectRelease
}
