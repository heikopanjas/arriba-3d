import IOKit.hid

/// Owned by the registration. Forward C pointers synchronously on the scheduled run loop.
final class ReportRelay {
    let callback: IOHIDReportCallback
    let context: UnsafeMutableRawPointer?
    unowned let tap: InputTap

    init(callback: @escaping IOHIDReportCallback, context: UnsafeMutableRawPointer?, tap: InputTap) {
        self.callback = callback
        self.context = context
        self.tap = tap
    }
}
