import AppKit
import SwiftUI
import Testing

@testable import Arriba3D
@testable import ArribaCore

@MainActor
struct CapViewTests {
    private let rest = CapPose(translation: .zero, rotation: .zero)

    @Test func redrawOnlyOnChange() throws -> Void {
        let renderer = CapRenderer()
        let centered = try #require(renderer.image(for: self.rest, scale: 2))
        #expect(centered === renderer.image(for: self.rest, scale: 2))
        let turned = CapPose(translation: .zero, rotation: SIMD3(0, 0, 350))
        let moved = try #require(renderer.image(for: turned, scale: 2))
        #expect(centered !== moved)
        let original = try #require(centered.dataProvider?.data)
        let rotated = try #require(moved.dataProvider?.data)
        #expect(CFEqual(original, rotated) == false)
        let reset = try #require(renderer.image(for: self.rest, scale: 2))
        let restored = try #require(reset.dataProvider?.data)
        #expect(CFEqual(original, restored) == true)
        let compact = try #require(renderer.image(for: self.rest, scale: 1))
        #expect(compact.width * 2 == centered.width)
    }

    @Test func spokenValues() async throws -> Void {
        let state = SpaceMouseState(translation: SIMD3(175, -88, 0), rotation: SIMD3(17, 0, -200), pressedButtons: [1])
        let frame = MonitorPresentation(status: .connected(model: "SpaceMouse Compact", method: .cable), state: state, rate: 120)
        let model = MonitorModel { frame }
        model.transition(frame.status)
        model.setVisible(true)
        defer { model.setVisible(false) }
        let monitor = MonitorView(model: model, motionOverride: false, retry: {})
        let host = NSHostingView(rootView: monitor.environment(\.accessibilityEnabled, true))
        let window = NSWindow(contentRect: NSRect(origin: .zero, size: host.fittingSize), styleMask: [.titled], backing: .buffered, defer: false)
        window.contentView = host
        defer { window.contentView = nil }
        host.layoutSubtreeIfNeeded()
        let deadline = ContinuousClock.now.advanced(by: .seconds(3))
        while host.accessibilityChildren()?.isEmpty != false && ContinuousClock.now < deadline {
            await Task.yield()
        }
        let children = try #require(host.accessibilityChildren() as? [NSObject])
        // SwiftUI accessibility nodes provide the AppKit selectors without protocol conformance.
        var values: [String: String] = [:]
        for node in children {
            guard node.responds(to: NSSelectorFromString("accessibilityLabel")),
                node.responds(to: NSSelectorFromString("accessibilityValue")),
                let label = node.value(forKey: "accessibilityLabel") as? String,
                let value = node.value(forKey: "accessibilityValue") as? String
            else { continue }
            values[label] = value
        }
        #expect(values["Connection"] == frame.status.title)
        #expect(values["X"] == "+175")
        #expect(values["Y"] == "-88")
        #expect(values["Z"] == "0")
        #expect(values["Rx"] == "+17")
        #expect(values["Ry"] == "0")
        #expect(values["Rz"] == "-200")
        #expect(values["Left button"] == "Pressed")
        #expect(values["Right button"] == "Released")
        #expect(values["Reports per second"] == Double(120).formatted(.number.precision(.fractionLength(1))))
    }

    @Test func keyboardToggle() throws -> Void {
        let model = MonitorModel { MonitorPresentation(status: .waiting) }
        let controller = MonitorWindow(model: model, retry: {})
        controller.show()
        let window = controller.window
        defer { window.close() }
        let reduced = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let key = try #require(
            NSEvent.keyEvent(
                with: .keyDown, location: .zero, modifierFlags: .command, timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber, context: nil,
                characters: "3", charactersIgnoringModifiers: "3", isARepeat: false, keyCode: 20))
        #expect(window.performKeyEquivalent(with: key) == true)
        #expect(model.showsCap(reduceMotion: reduced) == reduced)
        #expect(window.performKeyEquivalent(with: key) == true)
        #expect(model.showsCap(reduceMotion: reduced) == (reduced == false))
    }

    @Test func accessibilityAndFallback() throws -> Void {
        let frame = MonitorPresentation(status: .connected(model: "Compact", method: .cable), state: SpaceMouseState(translation: SIMD3(175, 0, 0)), rate: 125)
        for reduced in [true, false] {
            for available in [true, false] {
                let model = MonitorModel { frame }
                model.transition(frame.status)
                model.setVisible(true)
                defer { model.setVisible(false) }
                let renderer = available ? CapRenderer() : CapRenderer(makeBitmap: { _ in nil })
                let monitor = MonitorView(model: model, renderer: renderer, motionOverride: reduced, retry: {})
                try self.render(monitor, width: reduced ? 480 : 748, dark: reduced)
                monitor.toggleCap()
                try self.render(monitor, width: reduced ? 748 : 480, dark: reduced)
                #expect(model.frame.translation.x == 175)
                #expect(model.frame.rate == 125)
                #expect(model.showsCap(reduceMotion: reduced) == reduced)
            }
        }
    }

    private func render(_ monitor: MonitorView, width: CGFloat, dark: Bool) throws -> Void {
        let host = NSHostingView(rootView: monitor)
        host.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
        host.setFrameSize(host.fittingSize)
        host.layoutSubtreeIfNeeded()
        let bitmap = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
        host.cacheDisplay(in: host.bounds, to: bitmap)
        #expect(host.bounds.width == width)
        #expect(host.bounds.height >= 300)
    }
}
