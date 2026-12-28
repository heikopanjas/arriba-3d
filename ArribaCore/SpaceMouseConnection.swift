/// One open endpoint with a single sequential reader.
protocol SpaceMouseConnection: Sendable {
    var model: String { get }
    var method: ConnectionMethod { get }

    /// Returns nil on removal. Other read failures throw.
    func read() async throws -> InputReport?

    /// Unblocks any pending read. Repeated calls are safe.
    func close() async -> Void
}
