@testable import ArribaCore

@MainActor
final class SimulatedConnection: SpaceMouseConnection {
    let model = "Fixture"
    let method: ConnectionMethod
    let queue = ReportQueue(capacity: 8)
    private(set) var closed = 0
    private(set) var reads = 0
    var deferred: CheckedContinuation<InputReport?, Never>?
    var delay = false

    init(method: ConnectionMethod = .cable) {
        self.method = method
    }

    func read() async throws(ConnectionFailure) -> InputReport? {
        self.reads += 1
        if self.delay == true {
            return await withCheckedContinuation { self.deferred = $0 }
        }
        return try await self.queue.read()
    }

    @MainActor func close() -> Void {
        self.closed += 1
        self.queue.finish()
    }

    var endpoint: SpaceMouseSession.Open {
        return { .success(self) }
    }
}
