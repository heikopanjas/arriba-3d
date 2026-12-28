/// The controller state displayed in the menu bar.
public enum ConnectionStatus: Sendable, Equatable {
    /// No supported controller is open.
    case waiting
    case opening
    case failed(ConnectionFailure)
    /// The current session is receiving input from this model.
    case connected(model: String, method: ConnectionMethod)

    /// Human-readable status for the current controller.
    public var title: String {
        switch self {
            case .waiting:
                return "Waiting for SpaceMouse"
            case .opening:
                return "Opening SpaceMouse"
            case .failed(let reason):
                return reason.message
            case .connected(let model, let method):
                return "\(model) · \(method.title) · Connected"
        }
    }

    /// True only while a controller is open.
    public var isConnected: Bool {
        switch self {
            case .connected:
                return true
            default:
                return false
        }
    }
}
