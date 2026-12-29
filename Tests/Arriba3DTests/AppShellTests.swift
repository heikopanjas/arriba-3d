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
        var requests = 0
        let session = SpaceMouseSession()
        let icon = MenuIcon(session: session)
        _ = icon.body
        let menu = StatusMenu(session: session, application: spy, showMonitor: { requests += 1 }, retry: {})
        _ = menu.body
        #expect(menu.session.status.title == "Waiting for SpaceMouse")
        menu.showMonitor()
        #expect(requests == 1)
        #expect(spy.requests == 0)
        menu.application.quitAction()
        #expect(spy.requests == 1)
    }
}
