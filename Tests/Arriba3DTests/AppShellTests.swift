import AppKit
import ArribaCore
import Testing

@testable import Arriba3D

@MainActor
struct AppShellTests {
    private final class ApplicationSpy: ApplicationTerminating {
        var requests = 0

        func terminate(_ sender: Any?) -> Void {
            self.requests += 1
        }
    }

    @Test func menuBarShell() -> Void {
        #expect(Bundle.main.bundleIdentifier == "com.panjas.arriba3d")
        #expect(Bundle.main.object(forInfoDictionaryKey: "LSUIElement") as? Bool == true)
        let spy = ApplicationSpy()
        let menu = StatusMenu(status: .waiting, application: spy, retry: {})
        _ = menu.body
        #expect(menu.status.title == "Waiting for SpaceMouse")
        #expect(spy.requests == 0)
        menu.application.quitAction()
        #expect(spy.requests == 1)
    }
}
