/// Recoverable failures reported when opening or reading a SpaceMouse.
public enum ConnectionFailure: Error, Sendable, CaseIterable {
    case denied
    case busy
    case unsupported
    case unavailable
    case overflow

    /// Explain why the current session stopped before offering Reconnect.
    public var message: String {
        switch self {
            case .denied:
                return "Access denied to SpaceMouse"
            case .busy:
                return "SpaceMouse in use by another app"
            case .unsupported:
                return "Unsupported SpaceMouse report layout"
            case .unavailable:
                return "SpaceMouse unavailable"
            case .overflow:
                return "Input queue full – reconnect to resume"
        }
    }
}
