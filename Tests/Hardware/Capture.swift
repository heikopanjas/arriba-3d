import Foundation

// Explicitly launched from the command line. Never included in the app or test scheme.
final class Capture {
    private var decoder = CompactReportDecoder()
    private let start = ProcessInfo.processInfo.systemUptime
    private var lastPrint = -1.0
    private var samples = 0

    func observe(id: UInt32, bytes: [UInt8]) -> Void {
        let elapsed = ProcessInfo.processInfo.systemUptime - self.start
        guard let report = HIDFrame.report(id: id, bytes: bytes), let state = self.decoder.decode(report) else {
            print("Rejected", id, bytes.count, bytes)
            return
        }
        self.samples += 1
        if id == 3 || elapsed - self.lastPrint >= 0.15 || state == SpaceMouseState() {
            print(String(format: "%.3f", elapsed), "id", id, "len", bytes.count, bytes, "T", state.translation, "R", state.rotation, "buttons", state.pressedButtons.sorted())
            self.lastPrint = elapsed
        }
    }

    func finish() -> Void {
        print("Capture ended.", self.samples, "accepted samples")
    }
}
