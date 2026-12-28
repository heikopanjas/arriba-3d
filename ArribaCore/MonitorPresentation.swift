/// One complete display sample. Disconnected samples are always neutral.
public struct MonitorPresentation: Equatable, Sendable {
    /// Current connection or recovery state.
    public let status: ConnectionStatus
    /// Raw X, Y and Z counts.
    public let translation: SIMD3<Int32>
    /// Raw Rx, Ry and Rz counts.
    public let rotation: SIMD3<Int32>
    /// Physical left button (usage 1).
    public let left: Bool
    /// Physical right button (usage 2).
    public let right: Bool
    /// Accepted reports per second over the latest sampling interval.
    public let rate: Double

    /// Begin a status transition with neutral controls.
    public init(status: ConnectionStatus) {
        self.init(status: status, state: SpaceMouseState(), rate: 0)
    }

    init(status: ConnectionStatus, state: SpaceMouseState, rate: Double) {
        self.status = status
        let current = status.isConnected == true ? state : SpaceMouseState()
        self.translation = current.translation
        self.rotation = current.rotation
        self.left = current.pressedButtons.contains(1)
        self.right = current.pressedButtons.contains(2)
        self.rate = status.isConnected == true ? rate : 0
    }
}
