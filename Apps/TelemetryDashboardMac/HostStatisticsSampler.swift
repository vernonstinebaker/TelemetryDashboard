import Darwin
import Foundation
import TelemetryDashboardKit

/// macOS-local sampler using only public Darwin APIs. GPU utilisation, SoC
/// temperature and SoC power draw have no public system-wide source, so the
/// returned sample deliberately leaves them nil.
@MainActor
public final class HostStatisticsSampler: MacMetricsSampling {
    private var previousTicks: [UInt64]?

    public init() {}

    public func sample(now: Date) -> TelemetrySample {
        let cpu = sampleCPU()
        let memory = sampleMemory()
        return TelemetrySample(
            cpu: cpu,
            memUsedMB: memory.used,
            memTotalMB: memory.total,
            cores: [],
            host: nil
        )
    }

    private func sampleCPU() -> UInt8? {
        var count = mach_msg_type_number_t(
            MemoryLayout<host_cpu_load_info_data_t>.size / MemoryLayout<integer_t>.size
        )
        var info = host_cpu_load_info_data_t()
        let status = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { ints in
                host_statistics64(mach_host_self(), HOST_CPU_LOAD_INFO, ints, &count)
            }
        }
        guard status == KERN_SUCCESS else { return nil }

        let current = [
            UInt64(info.cpu_ticks.0),
            UInt64(info.cpu_ticks.1),
            UInt64(info.cpu_ticks.2),
            UInt64(info.cpu_ticks.3),
        ]
        defer { previousTicks = current }
        guard let previous = previousTicks, current.count == previous.count else { return nil }
        let deltas = zip(current, previous).map { $0 >= $1 ? $0 - $1 : 0 }
        let total = deltas.reduce(0, +)
        let idle = deltas[Int(CPU_STATE_IDLE)]
        return MacMetrics.cpuPercent(idleDelta: idle, totalDelta: total)
    }

    private func sampleMemory() -> (used: UInt32?, total: UInt32?) {
        var count = mach_msg_type_number_t(
            MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size
        )
        var stats = vm_statistics64_data_t()
        let status = withUnsafeMutablePointer(to: &stats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { ints in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, ints, &count)
            }
        }
        guard status == KERN_SUCCESS else { return (nil, nil) }
        var pageSize: vm_size_t = 0
        guard host_page_size(mach_host_self(), &pageSize) == KERN_SUCCESS else { return (nil, nil) }
        let pages = UInt64(stats.active_count)
            + UInt64(stats.inactive_count)
            + UInt64(stats.wire_count)
            + UInt64(stats.compressor_page_count)
        return MacMetrics.memory(
            pageSize: UInt64(pageSize),
            activePages: pages,
            inactivePages: 0,
            wiredPages: 0,
            compressedPages: 0,
            totalBytes: ProcessInfo.processInfo.physicalMemory
        )
    }
}
