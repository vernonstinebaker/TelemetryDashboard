import Foundation
import TelemetryDashboardKit
#if canImport(Darwin)
import Darwin
#endif

/// macOS sampler: CPU, per-core CPU and memory from public Darwin APIs; GPU,
/// temperature and power from `MacSensorReader`. Each call is a full, real
/// sample; put a `SampleCache` in front of it to absorb request bursts.
public final class MacSystemSampler: MacMetricsSampling, @unchecked Sendable {
    private let lock = NSLock()
    private let sensors = MacSensorReader()
    private let host: String?
    /// One send right for the sampler's lifetime; every `mach_host_self()`
    /// call adds a user reference that must be deallocated.
    private let hostPort = mach_host_self()
    private var previousTicks: [UInt64]?
    private var previousCoreTicks: [[UInt64]] = []

    /// `host` is resolved once here, never per sample.
    public init(host: String? = AgentHostName.resolve()) {
        self.host = host
    }

    deinit {
        mach_port_deallocate(mach_task_self_, hostPort)
    }

    public func sample(now: Date) -> TelemetrySample {
        lock.withLock {
            let cpu = sampleCPU()
            let memory = sampleMemory()
            return TelemetrySample(
                version: .v2,
                cpu: cpu,
                gpu: sensors.gpuUtilization(),
                memUsedMB: memory.used,
                memTotalMB: memory.total,
                temperatureC: sensors.temperatureCelsius(),
                powerDeciwatts: sensors.packagePowerWatts().map { UInt32(($0 * 10).rounded()) },
                cores: sampleCoreCPU(),
                host: host
            )
        }
    }

    private func sampleCoreCPU() -> [UInt8] {
        #if os(macOS)
        var cpuCount: natural_t = 0
        var info: processor_info_array_t?
        var infoCount: mach_msg_type_number_t = 0
        guard host_processor_info(
            hostPort,
            PROCESSOR_CPU_LOAD_INFO,
            &cpuCount,
            &info,
            &infoCount
        ) == KERN_SUCCESS, let info else { return [] }
        defer {
            vm_deallocate(
                mach_task_self_,
                vm_address_t(bitPattern: info),
                vm_size_t(infoCount) * vm_size_t(MemoryLayout<integer_t>.stride)
            )
        }

        var current: [[UInt64]] = []
        current.reserveCapacity(Int(cpuCount))
        for index in 0..<Int(cpuCount) {
            let base = index * Int(CPU_STATE_MAX)
            current.append([
                UInt64(info[base]),
                UInt64(info[base + 1]),
                UInt64(info[base + 2]),
                UInt64(info[base + 3]),
            ])
        }

        let previous = previousCoreTicks
        previousCoreTicks = current
        guard previous.count == current.count else { return [] }

        return zip(current, previous).prefix(32).compactMap { now, before in
            let deltas = zip(now, before).map { $0 >= $1 ? $0 - $1 : 0 }
            let total = deltas.reduce(0, +)
            let idle = deltas[Int(CPU_STATE_IDLE)]
            return MacMetrics.cpuPercent(idleDelta: idle, totalDelta: total)
        }
        #else
        return []
        #endif
    }

    private func sampleCPU() -> UInt8? {
        #if os(macOS)
        var count = mach_msg_type_number_t(
            MemoryLayout<host_cpu_load_info_data_t>.size / MemoryLayout<integer_t>.size
        )
        var info = host_cpu_load_info_data_t()
        let status = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { ints in
                host_statistics64(hostPort, HOST_CPU_LOAD_INFO, ints, &count)
            }
        }
        guard status == KERN_SUCCESS else { return nil }
        let current = [
            UInt64(info.cpu_ticks.0),
            UInt64(info.cpu_ticks.1),
            UInt64(info.cpu_ticks.2),
            UInt64(info.cpu_ticks.3),
        ]
        let previous = previousTicks
        previousTicks = current
        guard let previous else { return nil }
        let deltas = zip(current, previous).map { $0 >= $1 ? $0 - $1 : 0 }
        return MacMetrics.cpuPercent(
            idleDelta: deltas[Int(CPU_STATE_IDLE)],
            totalDelta: deltas.reduce(0, +)
        )
        #else
        return nil
        #endif
    }

    private func sampleMemory() -> (used: UInt32?, total: UInt32?) {
        #if os(macOS)
        var count = mach_msg_type_number_t(
            MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size
        )
        var stats = vm_statistics64_data_t()
        let status = withUnsafeMutablePointer(to: &stats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { ints in
                host_statistics64(hostPort, HOST_VM_INFO64, ints, &count)
            }
        }
        guard status == KERN_SUCCESS else { return (nil, nil) }
        var pageSize: vm_size_t = 0
        guard host_page_size(hostPort, &pageSize) == KERN_SUCCESS else { return (nil, nil) }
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
        #else
        return (nil, nil)
        #endif
    }
}
