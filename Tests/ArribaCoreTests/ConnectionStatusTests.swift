import ArribaCore
import Testing

struct ConnectionStatusTests {
    @Test func waitingForController() -> Void {
        #expect(ConnectionStatus.waiting.title == "Waiting for SpaceMouse")
    }

    @Test func connectedModelIsIdentified() -> Void {
        for (method, label) in [(ConnectionMethod.cable, "USB"), (.receiver, "Receiver"), (.bluetooth, "Bluetooth")] {
            #expect(ConnectionStatus.connected(model: "SpaceMouse Compact", method: method).title == "SpaceMouse Compact · \(label) · Connected")
        }
    }
}

extension ConnectionStatusTests {
    @Test func statusMessages() -> Void {
        #expect(ConnectionStatus.opening.title == "Opening SpaceMouse")
        #expect(ConnectionStatus.waiting.isConnected == false)
        #expect(ConnectionStatus.connected(model: "Compact", method: .cable).isConnected == true)
        for failure in ConnectionFailure.allCases {
            #expect(ConnectionStatus.failed(failure).title == failure.message)
        }
    }
}
