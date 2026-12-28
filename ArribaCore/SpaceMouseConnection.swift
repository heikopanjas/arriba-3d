/// One open endpoint with a single sequential reader.
protocol SpaceMouseConnection: Sendable {
    var model: String { get }
    var method: ConnectionMethod { get }

    /// Returns nil on removal. Other read failures throw.
    func read() async throws(ConnectionFailure) -> InputReport?

    /// Unblocks any pending read. Repeated calls are safe.
    @MainActor func close() -> Void
}
