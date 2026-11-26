import Foundation
import Testing
@testable import TelemetryDashboardKit

@Suite struct MacMetricsTests {
    @Test func macCpuDeltaMatchesKnownTicks() {
        #expect(MacMetrics.cpuPercent(idleDelta: 7_500, totalDelta: 10_000) == 25)
        #expect(MacMetrics.cpuPercent(idleDelta: 10_000, totalDelta: 10_000) == 0)
        #expect(MacMetrics.cpuPercent(idleDelta: 0, totalDelta: 10_000) == 100)
    }

    @Test func macCpuRejectsResetAndZero() {
        #expect(MacMetrics.cpuPercent(idleDelta: 20, totalDelta: 10) == nil)
        #expect(MacMetrics.cpuPercent(idleDelta: 0, totalDelta: 0) == nil)
    }

    @Test func macMemoryNeverUnderflows() {
        let memory = MacMetrics.memory(
            pageSize: 16_384,
            activePages: 100,
            inactivePages: 50,
            wiredPages: 25,
            compressedPages: 5,
            totalBytes: 16_384 * 1_000
        )
        #expect(memory.used == 2)
        #expect(memory.total == 16)
    }

    @Test func macMemoryRejectsImpossiblePages() {
        let memory = MacMetrics.memory(
            pageSize: 4_096,
            activePages: 1_000,
            inactivePages: 0,
            wiredPages: 0,
            compressedPages: 0,
            totalBytes: 4_096
        )
        #expect(memory.used == nil)
        #expect(memory.total == nil)
    }

    @Test func macUnavailableMetricsAreNil() {
        let sample = TelemetrySample(
            cpu: 25,
            memUsedMB: 1,
            memTotalMB: 16,
            host: nil
        )
        #expect(sample.gpu == nil)
        #expect(sample.temperatureC == nil)
        #expect(sample.powerDeciwatts == nil)
        #expect(sample.gpuMHz == nil)
        #expect(sample.gpuStuck == nil)
    }
}
