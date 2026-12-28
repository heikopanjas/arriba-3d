/// The controller's connection, independent of the model and report format.
enum ConnectionMethod: Sendable {
    case cable
    case receiver
    case bluetooth
}
