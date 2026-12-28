struct CompactReportDecoder: SpaceMouseDecoder {
    private(set) var state = SpaceMouseState()

    mutating func decode(_ report: InputReport) -> SpaceMouseState? {
        let bytes = report.payload
        switch (report.id, bytes.count) {
            case (0x01, 6):
                self.state.translation = Self.axes(bytes)
            case (0x02, 6):
                self.state.rotation = Self.axes(bytes)
            case (0x03, 2):
                // Only the two low bits are button usages. The remaining 14 bits are padding.
                self.state.pressedButtons = CompactDeviceDefinition.buttonStates[Int(bytes[0] & 0x03)]
            default:
                return nil
        }
        return self.state
    }

    private static func axes(_ bytes: [UInt8]) -> SIMD3<Int32> {
        // Assemble each little-endian word before sign extension. HID buffers may be unaligned.
        func axis(at index: Int) -> Int32 {
            let word = UInt16(bytes[index]) | (UInt16(bytes[index + 1]) << 8)
            return Int32(Int16(bitPattern: word))
        }

        return SIMD3(axis(at: 0), axis(at: 2), axis(at: 4))
    }
}
