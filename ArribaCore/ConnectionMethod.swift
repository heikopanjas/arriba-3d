/// The controller's connection, independent of the model and report format.
public enum ConnectionMethod: Sendable {
    case cable
    case receiver
    case bluetooth

    var title: String {
        switch self {
            case .cable:
                return "USB"
            case .receiver:
                return "Receiver"
            case .bluetooth:
                return "Bluetooth"
        }
    }
}
