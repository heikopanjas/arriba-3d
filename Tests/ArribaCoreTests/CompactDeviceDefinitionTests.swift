import Testing

@testable import ArribaCore

struct CompactDeviceDefinitionTests {
    @Test func verifiedInterfaceOnly() -> Void {
        #expect(CompactDeviceDefinition.matches(vendorID: 0x256F, productID: 0xC635, usagePage: 1, usage: 8) == true)
        #expect(CompactDeviceDefinition.matches(vendorID: 0, productID: 0xC635, usagePage: 1, usage: 8) == false)
        #expect(CompactDeviceDefinition.matches(vendorID: 0x256F, productID: 0, usagePage: 1, usage: 8) == false)
        #expect(CompactDeviceDefinition.matches(vendorID: 0x256F, productID: 0xC635, usagePage: 2, usage: 8) == false)
        #expect(CompactDeviceDefinition.matches(vendorID: 0x256F, productID: 0xC635, usagePage: 1, usage: 2) == false)
        #expect(CompactDeviceDefinition.axisRange == -350 ... 350)
        #expect(CompactDeviceDefinition.buttonNumbers == 1 ... 2)
    }
}
