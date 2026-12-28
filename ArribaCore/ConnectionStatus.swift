/// The controller state displayed in the menu bar.
public enum ConnectionStatus: Sendable {
    /// No supported controller is open.
    case waiting
    /// The current session is receiving input from this model.
    case connected(model: String)

    /// Human-readable status for the current controller.
    public var title: String {
        switch self {
            case .waiting:
                return "Waiting for SpaceMouse"
            case .connected(let model):
                return "\(model) connected"
        }
    }
}
