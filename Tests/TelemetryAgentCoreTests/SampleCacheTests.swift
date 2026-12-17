import Foundation
import Testing
import TelemetryDashboardKit
@testable import TelemetryAgentCore

@Suite struct SampleCacheTests {
    @Test func reusesSampleWithinTTL() {
        let sampler = CountingSampler()
        let clock = ManualClock(100)
        let cache = SampleCache(sampler: sampler, ttl: 0.75, uptime: clock.read)

        let first = cache.current()
        clock.advance(0.5)
        let second = cache.current()

        #expect(sampler.calls == 1)
        #expect(first.sample == second.sample)
        #expect(first.ageSeconds == 0)
        #expect(second.ageSeconds == 0.5)
    }

    @Test func refreshesOnceTTLElapses() {
        let sampler = CountingSampler()
        let clock = ManualClock(100)
        let cache = SampleCache(sampler: sampler, ttl: 0.75, uptime: clock.read)

        let first = cache.current()
        clock.advance(0.75)
        let second = cache.current()

        #expect(sampler.calls == 2)
        #expect(first.sample.cpu == nil)
        #expect(second.sample.cpu == 2)
        #expect(second.ageSeconds == 0)
    }

    @Test func firstSamplePassesThroughUnchanged() {
        let sampler = CountingSampler()
        let cache = SampleCache(sampler: sampler, uptime: ManualClock(5).read)
        #expect(cache.current().sample == TelemetrySample(cpu: nil, cores: [], host: "fake.local"))
    }

    @Test func clockGoingBackwardsForcesRefresh() {
        let sampler = CountingSampler()
        let clock = ManualClock(100)
        let cache = SampleCache(sampler: sampler, ttl: 0.75, uptime: clock.read)
        _ = cache.current()
        clock.advance(-10)
        _ = cache.current()
        #expect(sampler.calls == 2)
    }

    @Test func concurrentBurstTakesOneRealSample() async {
        let sampler = CountingSampler(delay: 0.05)
        let cache = SampleCache(sampler: sampler, ttl: 0.75, uptime: ManualClock(100).read)

        await withTaskGroup(of: TelemetrySample.self) { group in
            for _ in 0..<32 {
                group.addTask { cache.current().sample }
            }
            var samples: [TelemetrySample] = []
            for await sample in group { samples.append(sample) }
            #expect(Set(samples.map(\.cpu)).count == 1)
        }
        #expect(sampler.calls == 1)
    }
}

/// Reports `cpu == nil` on its first call (no tick delta yet), then the call count.
private final class CountingSampler: MacMetricsSampling, @unchecked Sendable {
    private let lock = NSLock()
    private let delay: TimeInterval
    private var count = 0

    init(delay: TimeInterval = 0) {
        self.delay = delay
    }

    var calls: Int { lock.withLock { count } }

    func sample(now: Date) -> TelemetrySample {
        if delay > 0 { Thread.sleep(forTimeInterval: delay) }
        let call = lock.withLock {
            count += 1
            return count
        }
        return TelemetrySample(cpu: call == 1 ? nil : UInt8(call), host: "fake.local")
    }
}

private final class ManualClock: @unchecked Sendable {
    private let lock = NSLock()
    private var value: TimeInterval

    init(_ value: TimeInterval) {
        self.value = value
    }

    var read: @Sendable () -> TimeInterval {
        { [self] in lock.withLock { value } }
    }

    func advance(_ seconds: TimeInterval) {
        lock.withLock { value += seconds }
    }
}
