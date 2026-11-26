import Foundation

/// macOS-side sampler contract. The Kit holds only the pure arithmetic and the
/// protocol; the Darwin `host_statistics64` implementation lives in the Mac app
/// target so the package tests never need a live machine's counters.
@MainActor public protocol MacMetricsSampling: Sendable {
    func sample(now: Date) -> TelemetrySample
}

public enum MacMetrics {
    /// CPU busy percentage from tick deltas. Idle and iowait are excluded, and
    /// counter resets return `nil` rather than a bogus value.
    public static func cpuPercent(idleDelta: UInt64, totalDelta: UInt64) -> UInt8? {
        guard totalDelta > 0, idleDelta <= totalDelta else { return nil }
        let busy = totalDelta - idleDelta
        let percent = (busy * 100) / totalDelta
        return UInt8(min(percent, 100))
    }

    /// Decimal MB used and total from VM page counts. Underflow is impossible
    /// by construction; an impossible total yields `nil`.
    public static func memory(
        pageSize: UInt64,
        activePages: UInt64,
        inactivePages: UInt64,
        wiredPages: UInt64,
        compressedPages: UInt64,
        totalBytes: UInt64
    ) -> (used: UInt32?, total: UInt32?) {
        guard pageSize > 0, totalBytes > 0 else { return (nil, nil) }
        let usedPages = activePages
            .addingReportingOverflow(inactivePages).partialValue
            .addingReportingOverflow(wiredPages).partialValue
            .addingReportingOverflow(compressedPages).partialValue
        let usedBytes = usedPages.multipliedReportingOverflow(by: pageSize)
        guard usedBytes.overflow == false else { return (nil, nil) }
        guard usedBytes.partialValue <= totalBytes else { return (nil, nil) }
        let used = usedBytes.partialValue / 1_000_000
        let total = totalBytes / 1_000_000
        guard used <= UInt64(UInt32.max), total <= UInt64(UInt32.max) else { return (nil, nil) }
        return (UInt32(used), UInt32(total))
    }
}
