import Combine

/// Single owner for discovery snapshots, connection lifetime and raw input.
@MainActor
public final class SpaceMouseSession: ObservableObject {
    typealias Open = @MainActor () async -> Result<any SpaceMouseConnection, ConnectionFailure>

    /// A complete status transition. Motion reports do not trigger menu redraws.
    @Published public private(set) var status = ConnectionStatus.waiting
    private(set) var selected: UInt64?
    private(set) var state = SpaceMouseState()
    private(set) var accepted = 0
    let rate: ReportRate
    private var candidates: [UInt64: Open] = [:]
    private var generation: UInt64 = 0
    private var active: (any SpaceMouseConnection)?
    private(set) var reader: Task<Void, Never>?

    /// Create an idle session using the system uptime clock.
    public convenience init() {
        self.init(rate: ReportRate())
    }

    init(rate: ReportRate) {
        self.rate = rate
    }

    /// Sample the current session without consuming or replaying input reports.
    public func presentation() -> MonitorPresentation {
        return MonitorPresentation(status: self.status, state: self.state, rate: self.rate.sample())
    }

    func update(_ available: [UInt64: Open]) -> Void {
        self.candidates = available
        if let selected = self.selected, available[selected] != nil { return }
        self.retry()
    }

    /// Invalidate the previous session before scheduling another open.
    public func retry() -> Void {
        self.invalidate()
        guard let candidate = self.candidates.min(by: { $0.key < $1.key }) else { return }
        self.selected = candidate.key
        self.status = .opening
        let token = self.generation
        self.reader = Task {
            guard self.generation == token else { return }
            let result = await candidate.value()
            await self.consume(result, endpoint: candidate.key, token: token)
        }
    }

    /// Stop reading and discard all previously discovered endpoints.
    public func stop() -> Void {
        self.candidates.removeAll()
        self.invalidate()
    }

    func discoveryFailed() -> Void {
        self.stop()
        self.status = .failed(.unavailable)
    }

    private func invalidate() -> Void {
        self.generation &+= 1
        if let reader = self.reader { reader.cancel() }
        self.reader = nil
        self.selected = nil
        self.state = SpaceMouseState()
        self.accepted = 0
        self.rate.reset()
        if let active = self.active { active.close() }
        self.active = nil
        self.status = .waiting
    }

    private func consume(_ result: Result<any SpaceMouseConnection, ConnectionFailure>, endpoint: UInt64, token: UInt64) async -> Void {
        switch result {
            case .failure(let failure):
                self.failed(failure, token: token)
            case .success(let connection):
                if self.generation == token {
                    self.active = connection
                    self.rate.reset()
                    self.status = .connected(model: connection.model, method: connection.method)
                    await self.read(connection, endpoint: endpoint, token: token)
                }
                else {
                    connection.close()
                }
        }
    }

    private func failed(_ failure: ConnectionFailure, token: UInt64) -> Void {
        guard token == self.generation else { return }
        let endpoint = self.selected
        self.invalidate()
        self.selected = endpoint
        self.status = .failed(failure)
    }

    private func read(_ connection: any SpaceMouseConnection, endpoint: UInt64, token: UInt64) async -> Void {
        var decoder = CompactReportDecoder()
        do {
            while let report = try await connection.read() {
                guard self.generation == token else { return }
                if let snapshot = decoder.decode(report) {
                    self.state = snapshot
                    self.accepted += 1
                    self.rate.record()
                }
            }
            guard self.generation == token else { return }
            self.candidates.removeValue(forKey: endpoint)
            self.retry()
        }
        catch {
            self.failed(error, token: token)
        }
    }
}
