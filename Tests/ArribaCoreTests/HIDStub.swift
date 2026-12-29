import Foundation
import IOKit.hid
import Testing

@testable import ArribaCore

@MainActor
final class HIDStub {
    var actions: [String] = []
    var result = kIOReturnSuccess
    var closeResult = kIOReturnSuccess
    var callbackActive: Bool {
        return self.callback != nil || self.context != nil
    }
    var capacity = 7
    var missingProperty = false
    private var callback: IOHIDReportCallback?
    private var context: UnsafeMutableRawPointer?

    var calls: HIDCalls<Int> {
        return HIDCalls(
            create: { _, service in service == 0 ? nil : Int(service) },
            property: { _, _ in return self.missingProperty == true ? nil : NSNumber(value: self.capacity) },
            open: { _, options in
                #expect(options == 0)
                self.actions.append("open")
                return self.result
            },
            register: { _, _, size, handler, context in
                #expect(size == 7)
                self.callback = handler
                self.context = context
                self.actions.append(handler == nil ? "clear" : "register")
            },
            schedule: { _, _, _ in self.actions.append("schedule") },
            unschedule: { _, _, _ in self.actions.append("unschedule") },
            close: { _, _ in
                self.actions.append("close")
                return self.closeResult
            })
    }

    func send(_ bytes: [UInt8], code: IOReturn = kIOReturnSuccess, withoutContext: Bool = false) -> Void {
        var storage = bytes
        storage.withUnsafeMutableBufferPointer { buffer in
            guard let pointer = buffer.baseAddress else { return }
            self.callback?(withoutContext ? nil : self.context, code, nil, kIOHIDReportTypeInput, UInt32(pointer.pointee), pointer, buffer.count)
        }
    }
}
