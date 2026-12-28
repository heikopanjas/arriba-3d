import AppKit

@MainActor
protocol ApplicationTerminating {
    func terminate(_ sender: Any?) -> Void
}

extension NSApplication: ApplicationTerminating {}

extension ApplicationTerminating {
    var quitAction: @MainActor () -> Void {
        return { self.terminate(nil) }
    }
}
