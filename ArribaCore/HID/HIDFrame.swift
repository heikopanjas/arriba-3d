/// Translate a Compact callback into an ID and payload without stripping a data byte twice.
enum HIDFrame {
    static func report(id: UInt32, bytes: [UInt8]) -> InputReport? {
        let size: Int
        switch id {
            case 1 ... 2:
                size = 6
            case 3:
                size = 2
            default:
                return nil
        }
        guard bytes.count == size + 1, bytes.first == UInt8(id) else { return nil }
        return InputReport(id: UInt8(id), payload: Array(bytes.dropFirst()))
    }
}
