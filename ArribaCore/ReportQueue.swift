/// One sequential consumer. On overflow invalidate even already-buffered reports.
@MainActor
final class ReportQueue {
    private let stream: AsyncStream<InputReport>
    private let continuation: AsyncStream<InputReport>.Continuation
    private var failure: ConnectionFailure?

    init(capacity: Int) {
        (self.stream, self.continuation) = AsyncStream.makeStream(bufferingPolicy: .bufferingOldest(capacity))
    }

    func push(_ report: InputReport) -> Void {
        switch self.continuation.yield(report) {
            case .dropped:
                self.fail(.overflow)
            default:
                break
        }
    }

    func read() async throws(ConnectionFailure) -> InputReport? {
        var iterator = self.stream.makeAsyncIterator()
        let next = await iterator.next()
        if let failure = self.failure { throw failure }
        return next
    }

    func fail(_ error: ConnectionFailure) -> Void {
        self.failure = error
        self.finish()
    }

    func finish() -> Void {
        self.continuation.finish()
    }
}
