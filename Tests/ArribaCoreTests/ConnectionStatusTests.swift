import ArribaCore
import Testing

struct ConnectionStatusTests {
    @Test func waitingForController() -> Void {
        #expect(ConnectionStatus.waiting.title == "Waiting for SpaceMouse")
    }

    @Test func connectedModelIsIdentified() -> Void {
        #expect(ConnectionStatus.connected(model: "SpaceMouse Compact").title == "SpaceMouse Compact connected")
    }
}
