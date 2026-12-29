import AppKit
import Combine
import SwiftUI
import Testing

@testable import Arriba3D
@testable import ArribaCore

@MainActor
struct MonitorTests {
    private let connected = ConnectionStatus.connected(model: "SpaceMouse Compact", method: .cable)

    @Test func visibleRefreshOnly() -> Void {
        var time: TimeInterval = 0
        var state = SpaceMouseState(translation: SIMD3(35, -276, 102))
        var reads = 0
        let model = MonitorModel(
            now: { time },
            sample: {
                reads += 1
                return MonitorPresentation(status: self.connected, state: state, rate: 81)
            })
        model.transition(self.connected)
        #expect(model.running == false)
        model.setVisible(true)
        #expect(model.running == true)
        #expect(model.frame.translation == state.translation)
        state.rotation = SIMD3(-346, -106, 0)
        model.tick()
        #expect(reads == 1)
        time = 0.017
        model.tick()
        #expect(model.frame.rotation == state.rotation)
        #expect(reads == 2)
        time = 0.04
        model.tick()
        #expect(reads == 3)
        model.setVisible(false)
        #expect(model.running == false)
        state.pressedButtons = [1, 2]
        state.translation = .zero
        time = 1
        model.tick()
        #expect(reads == 3)
        #expect(model.frame.left == false)
        model.setVisible(true)
        #expect(reads == 4)
        #expect(model.frame.left == true)
        #expect(model.frame.right == true)
        #expect(model.frame.translation == .zero)
        model.transition(.failed(.unavailable))
        #expect(model.running == false)
        #expect(model.frame == MonitorPresentation(status: .failed(.unavailable)))
        model.transition(self.connected)
        #expect(model.running == true)
        model.setVisible(false)
    }

    @Test func publicationBudget() -> Void {
        var time: TimeInterval = 0
        var state = SpaceMouseState()
        let model = MonitorModel(
            now: { time },
            sample: {
                return MonitorPresentation(status: self.connected, state: state, rate: 1000)
            })
        model.transition(self.connected)
        var publications = 0
        let observation = model.$frame.dropFirst().sink { _ in publications += 1 }
        model.setVisible(true)
        for millisecond in 1 ..< 1000 {
            time = Double(millisecond) / 1000
            state.translation.x = Int32(millisecond)
            model.tick()
        }
        #expect((1 ... 60).contains(publications))
        #expect(model.frame.translation.x >= 980)
        time = 1.1
        model.tick()
        #expect(model.frame.translation.x == 999)
        let settled = publications
        time = 2
        model.tick()
        #expect(publications == settled)
        model.setVisible(false)
        observation.cancel()
    }

    @Test func singleWindow() -> Void {
        let delegate = AppDelegate()
        let event = Notification(name: NSApplication.didFinishLaunchingNotification)
        delegate.applicationDidFinishLaunching(event)
        delegate.showMonitor()
        let first = delegate.monitorWindow.window
        #expect(first.isVisible == true)
        delegate.showMonitor()
        #expect(first === delegate.monitorWindow.window)
        first.close()
        #expect(first.isVisible == false)
        delegate.showMonitor()
        #expect(first === delegate.monitorWindow.window)
        #expect(first.isVisible == true)
        first.close()
        delegate.applicationWillTerminate(event)
    }

    @Test func hiddenWindowKeepsOneSession() async throws -> Void {
        let session = SpaceMouseSession()
        let source = SimulatedConnection()
        let delegate = AppDelegate(session: session, discovery: HIDDiscovery(session: session), enabled: false)
        let event = Notification(name: NSApplication.didFinishLaunchingNotification)
        delegate.applicationDidFinishLaunching(event)
        let menu = StatusMenu(session: delegate.session, application: NSApplication.shared, showMonitor: delegate.showMonitor, retry: delegate.wake)
        let icon = MenuIcon(session: delegate.session)
        #expect(menu.session.status == .waiting)
        #expect(icon.session.status.iconName == "CompactWaiting")
        let controller = delegate.monitorWindow
        defer {
            controller.window.close()
            delegate.applicationWillTerminate(event)
        }

        session.update([7: source.endpoint])
        source.queue.push(InputReport(id: 1, payload: [35, 0, 236, 254, 102, 0]))
        try await self.wait { session.accepted == 1 }
        #expect(menu.session.status.title == "Fixture · USB · Connected")
        #expect(icon.session.status.iconName == "CompactConnected")
        menu.showMonitor()
        #expect(controller.window.collectionBehavior.contains(.moveToActiveSpace))
        #expect(controller.window.collectionBehavior.contains(.fullScreenAuxiliary))
        #expect(controller.model.frame.translation == SIMD3(35, -276, 102))
        #expect(controller.model.running == true)
        controller.updateVisibility([])
        #expect(controller.model.running == false)
        controller.updateVisibility(.visible)
        #expect(controller.model.running == true)
        controller.window.orderOut(nil)
        controller.windowDidChangeOcclusionState(Notification(name: NSWindow.didChangeOcclusionStateNotification, object: controller.window))
        #expect(controller.model.running == false)
        source.queue.push(InputReport(id: 3, payload: [3, 0]))
        source.queue.push(InputReport(id: 3, payload: [2, 0]))
        source.queue.push(InputReport(id: 2, payload: [166, 254, 150, 255, 0, 0]))
        try await self.wait { session.accepted == 4 }
        #expect(controller.model.frame.rotation == .zero)
        delegate.showMonitor()
        #expect(controller.model.frame.rotation == SIMD3(-346, -106, 0))
        #expect(controller.model.frame.left == false)
        #expect(controller.model.frame.right == true)
        #expect(source.closed == 0)
        #expect(source.reads == 5)
        session.stop()
        #expect(menu.session.status == .waiting)
        #expect(icon.session.status.iconName == "CompactWaiting")
        #expect(controller.model.frame == MonitorPresentation(status: .waiting))
        #expect(controller.model.running == false)
        #expect(source.closed == 1)
    }

    private func wait(for condition: () -> Bool) async throws -> Void {
        let deadline = ContinuousClock.now.advanced(by: .seconds(3))
        while condition() == false && ContinuousClock.now < deadline {
            await Task.yield()
        }
        try #require(condition() == true)
    }

    @Test func layouts() throws -> Void {
        for status in [ConnectionStatus.waiting, .opening, .failed(.unsupported), .failed(.overflow), self.connected] {
            let state = SpaceMouseState(translation: SIMD3(175, -88, 0), rotation: SIMD3(-32768, 32767, 1), pressedButtons: [1])
            let frame = MonitorPresentation(status: status, state: state, rate: 84)
            let model = MonitorModel { frame }
            model.transition(status)
            model.setVisible(true)
            defer { model.setVisible(false) }
            var retries = 0
            let view = MonitorView(model: model, motionOverride: true, retry: { retries += 1 })
            let host = NSHostingView(rootView: view)
            host.setFrameSize(host.fittingSize)
            host.layoutSubtreeIfNeeded()
            let image = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
            host.cacheDisplay(in: host.bounds, to: image)
            #expect(host.bounds.width == 480)
            #expect(host.bounds.height >= 300)
            if status == .failed(.unsupported) {
                view.retry()
                #expect(retries == 1)
            }
        }
    }
}
