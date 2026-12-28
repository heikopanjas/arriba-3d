/// USB HID identity and logical limits from the wired Compact descriptor.
enum CompactDeviceDefinition {
    static let vendorID = 0x256F
    static let productID = 0xC635
    static let usagePage = 0x01
    static let usage = 0x08
    static let axisRange: ClosedRange<Int32> = -350 ... 350
    static let buttonNumbers = 1 ... 2
    // HID usages indexed by the two-bit mask. H1 confirmed 1 is left and 2 is right.
    static let buttonStates: [Set<Int>] = [[], [1], [2], [1, 2]]

    static func matches(vendorID: Int, productID: Int, usagePage: Int, usage: Int) -> Bool {
        return (vendorID, productID, usagePage, usage) == (Self.vendorID, Self.productID, Self.usagePage, Self.usage)
    }
}
