import Testing

@testable import ArribaCore

@MainActor
struct SessionTests {
    private func wait(for condition: () -> Bool) async throws -> Void {
        let deadline = ContinuousClock.now.advanced(by: .seconds(3))
        while condition() == false && ContinuousClock.now < deadline {
            await Task.yield()
        }
        try #require(condition() == true)
    }

    @Test(arguments: [ConnectionMethod.cable, .receiver, .bluetooth])
    func replay(method: ConnectionMethod) async throws -> Void {
        let source = SimulatedConnection(method: method)
        var time: Double = 0
        let session = SpaceMouseSession(rate: ReportRate(now: { time }))
        session.update([2: source.endpoint])
        #expect(session.status == .opening)
        try await self.wait { source.reads == 1 }
        #expect(session.status == .connected(model: source.model, method: method))
        for (index, step) in CompactReplayStep.steps.enumerated() {
            source.queue.push(step.report)
            try await self.wait { source.reads == index + 2 }
            #expect(session.state == step.expected)
        }
        #expect(session.accepted == 5)
        time += 2
        let frame = session.presentation()
        #expect(frame.rate == 2.5)
        #expect(frame.translation == SIMD3(1, -1, 350))
        #expect(frame.rotation == SIMD3(-350, 0, 2))
        let reader = try #require(session.reader)
        session.stop()
        #expect(source.closed == 1)
        #expect(session.rate.sample() == 0)
        await reader.value
        #expect(session.state == SpaceMouseState())
        #expect(session.accepted == 0)
        try await self.wait { source.closed == 1 }
    }

    @Test func stableSelectionAndLateRead() async throws -> Void {
        let old = SimulatedConnection()
        let current = SimulatedConnection()
        old.delay = true
        let session = SpaceMouseSession()
        session.update([9: current.endpoint, 3: old.endpoint])
        try await self.wait { old.deferred != nil }
        session.update([1: current.endpoint, 3: old.endpoint])
        #expect(session.selected == 3)
        let reader = try #require(session.reader)
        session.update([1: current.endpoint])
        try await self.wait { current.reads == 1 }
        old.deferred?.resume(returning: CompactReplayStep.steps[0].report)
        await reader.value
        #expect(old.closed == 1)
        #expect(session.state == SpaceMouseState())
        current.queue.finish()
        try await self.wait { current.closed == 1 }
        #expect(session.status == .waiting)
    }

    @Test func staleOpenAndRetry() async throws -> Void {
        let stale = SimulatedConnection()
        var pending: CheckedContinuation<Result<any SpaceMouseConnection, ConnectionFailure>, Never>?
        let session = SpaceMouseSession()
        session.update([2: { await withCheckedContinuation { pending = $0 } }])
        try await self.wait { pending != nil }
        session.stop()
        session.update([2: { .failure(.denied) }])
        try await self.wait { session.status == .failed(.denied) }
        pending?.resume(returning: .success(stale))
        try await self.wait { stale.closed == 1 }
        #expect(session.status == .failed(.denied))
        let replacement = SimulatedConnection()
        session.update([2: replacement.endpoint])
        session.retry()
        try await self.wait { replacement.reads == 1 }
        replacement.queue.fail(.unavailable)
        try await self.wait { replacement.closed == 1 }
        #expect(session.status == .failed(.unavailable))
        session.stop()
    }

    @Test func stoppedBeforeOpening() async throws -> Void {
        let session = SpaceMouseSession()
        session.update([
            1: {
                Issue.record("A removed device must never be opened")
                return .failure(.unavailable)
            }
        ])
        let reader = try #require(session.reader)
        session.stop()
        await reader.value
        #expect(session.status == .waiting)
    }

    @Test func burstAndRecovery() async throws -> Void {
        let session = SpaceMouseSession()
        let source = SimulatedConnection()
        session.update([1: source.endpoint])
        try await self.wait { source.reads == 1 }
        let pressed = InputReport(id: 3, payload: [3, 0])
        let released = InputReport(id: 3, payload: [0, 0])
        for _ in 0 ..< 12 { source.queue.push(pressed) }
        source.queue.push(released)
        try await self.wait { session.status == .failed(.overflow) }
        #expect(session.state == SpaceMouseState())
        #expect(source.closed == 1)
        let replacement = SimulatedConnection()
        session.update([1: replacement.endpoint])
        session.retry()
        try await self.wait { replacement.reads == 1 }
        for _ in 0 ..< 6 { replacement.queue.push(pressed) }
        replacement.queue.push(released)
        try await self.wait { replacement.reads == 8 }
        #expect(session.accepted == 7)
        #expect(session.state == SpaceMouseState())
        session.stop()
    }

    @Test func boundedQueue() async throws -> Void {
        let queue = ReportQueue(capacity: 2)
        for step in CompactReplayStep.steps {
            queue.push(step.report)
        }
        await #expect(throws: ConnectionFailure.overflow) { try await queue.read() }
        queue.finish()
        queue.finish()
        let cancelled = ReportQueue(capacity: 1)
        let reader = Task { try await cancelled.read() }
        reader.cancel()
        let value = try await reader.value
        #expect(value == nil)
    }

    @Test func elapsedRate() -> Void {
        var time: Double = 10
        let counter = ReportRate(now: { time })
        counter.record()
        #expect(counter.sample() == 0)
        counter.record()
        time += 2
        #expect(counter.sample() == 1)
        time += 1
        #expect(counter.sample() == 0)
        counter.record()
        counter.reset()
        time += 1
        #expect(counter.sample() == 0)
    }

    @Test func staleFailure() async throws -> Void {
        var pending: CheckedContinuation<Result<any SpaceMouseConnection, ConnectionFailure>, Never>?
        let session = SpaceMouseSession()
        session.update([2: { await withCheckedContinuation { pending = $0 } }])
        try await self.wait { pending != nil }
        let current = SimulatedConnection()
        let reader = try #require(session.reader)
        session.update([3: current.endpoint])
        try await self.wait { current.reads == 1 }
        pending?.resume(returning: .failure(.busy))
        await reader.value
        current.queue.push(CompactReplayStep.steps[0].report)
        try await self.wait { current.reads == 2 }
        #expect(session.status == .connected(model: current.model, method: current.method))
        session.stop()
    }
}
