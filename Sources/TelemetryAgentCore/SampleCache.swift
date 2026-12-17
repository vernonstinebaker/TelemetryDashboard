import Foundation
import TelemetryDashboardKit

/// Shares one real sample across bursts of `/stat` and `/healthz` requests so
/// several dashboards and menu-bar items polling together cost one sensor scan.
///
/// Callers that arrive while a sample is being taken wait for it rather than
/// starting their own. CPU percentages stay correct: the sampler's tick deltas
/// span successive *real* samples, however far apart, and the first real
/// sample still reports CPU as unknown.
public final class SampleCache: @unchecked Sendable {
    /// Shorter than a 1 Hz poll interval, so a single poller always gets a
    /// fresh sample and only concurrent pollers share one.
    public static let defaultTTL: TimeInterval = 0.75

    private let sampler: any MacMetricsSampling
    private let ttl: TimeInterval
    private let uptime: @Sendable () -> TimeInterval
    private let lock = NSLock()
    private var cached: (sample: TelemetrySample, takenAt: TimeInterval)?

    /// `uptime` must be monotonic; wall-clock jumps must not extend the TTL.
    public init(
        sampler: any MacMetricsSampling,
        ttl: TimeInterval = SampleCache.defaultTTL,
        uptime: @escaping @Sendable () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }
    ) {
        self.sampler = sampler
        self.ttl = ttl
        self.uptime = uptime
    }

    public func current() -> (sample: TelemetrySample, ageSeconds: TimeInterval) {
        lock.withLock {
            let now = uptime()
            if let cached, now >= cached.takenAt, now - cached.takenAt < ttl {
                return (cached.sample, now - cached.takenAt)
            }
            let sample = sampler.sample(now: Date())
            cached = (sample, now)
            return (sample, 0)
        }
    }
}
