import Darwin
import Foundation
import Testing
import TelemetryDashboardKit
@testable import TelemetryAgentCore

/// Real-hardware soak. Each real sample takes ~0.1 s (the HID temperature
/// read), so the default count keeps `swift test` quick; set
/// `TELEMETRY_SOAK_SAMPLES=300` for a longer run.
@Suite(.serialized) struct AgentSamplerTests {
    private static let soakSamples = ProcessInfo.processInfo.environment["TELEMETRY_SOAK_SAMPLES"]
        .flatMap(Int.init) ?? 40

    @Test func firstSampleHasNoCPUDelta() {
        let sample = MacSystemSampler(host: "first.local").sample(now: Date())
        #expect(sample.cpu == nil)
        #expect(sample.cores.isEmpty)
        #expect(sample.memTotalMB != nil)
    }

    @Test func repeatedSamplingStaysSaneAndDoesNotLeak() {
        let sampler = MacSystemSampler(host: "soak.local")
        for _ in 0..<5 { _ = sampler.sample(now: Date()) }

        let before = Self.mallocInUse()
        for _ in 0..<Self.soakSamples {
            let sample = sampler.sample(now: Date())
            #expect(sample.host == "soak.local")
            #expect(sample.cpu.map { $0 <= 100 } ?? true)
            #expect((1...32).contains(sample.cores.count))
            #expect(sample.cores.allSatisfy { $0 <= 100 })
            #expect(sample.memTotalMB.map { $0 > 0 } ?? false)
            #expect(sample.memUsedMB.map { $0 <= sample.memTotalMB ?? 0 } ?? false)
            #expect(sample.temperatureC.map { (1..<150).contains($0) } ?? true)
            #expect(sample.gpu.map { $0 <= 100 } ?? true)
        }
        let after = Self.mallocInUse()

        // The pre-fix HID read alone leaked ~1,500 blocks (~90 KB) per sample.
        let blocksPerSample = Double(after.blocks - before.blocks) / Double(Self.soakSamples)
        let bytesPerSample = Double(after.bytes - before.bytes) / Double(Self.soakSamples)
        #expect(blocksPerSample < 50, "malloc blocks grew \(blocksPerSample) per sample")
        #expect(bytesPerSample < 8_192, "malloc bytes grew \(bytesPerSample) per sample")
    }

    private static func mallocInUse() -> (blocks: Int, bytes: Int) {
        var stats = malloc_statistics_t()
        malloc_zone_statistics(nil, &stats)
        return (Int(stats.blocks_in_use), Int(stats.size_in_use))
    }
}
