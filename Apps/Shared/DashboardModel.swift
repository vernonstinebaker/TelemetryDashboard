import Foundation
import Observation
import TelemetryDashboardKit

/// The dashboard is a view only: it fetches every configured/discovered agent
/// concurrently and keeps one card of state per device.
@MainActor
@Observable
public final class DashboardModel {
    public private(set) var readings: [String: DeviceReading] = [:]
    public let store: DeviceStore

    private let fetcher: any SparkFetching
    private let discoverer: any DeviceDiscovering
    private let snapshotStore: WidgetSnapshotStore
    private let now: () -> Date
    private var refreshTask: Task<Void, Never>?

    public init(
        store: DeviceStore = DeviceStore(),
        fetcher: any SparkFetching = URLSessionSparkFetcher(),
        discoverer: any DeviceDiscovering = BonjourDeviceDiscoverer(),
        snapshotDirectory: URL? = AppIdentity.directory(),
        now: @escaping () -> Date = Date.init
    ) {
        self.store = store
        self.fetcher = fetcher
        self.discoverer = discoverer
        self.snapshotStore = WidgetSnapshotStore(
            directory: snapshotDirectory ?? FileManager.default.temporaryDirectory
        )
        self.now = now
    }

    public var orderedReadings: [DeviceReading] {
        store.devices.map { device in
            readings[device.id] ?? DeviceReading(device: device)
        }
    }

    public var selectedReading: DeviceReading {
        let device = store.selected ?? .localAgent
        return readings[device.id] ?? DeviceReading(device: device)
    }

    public var sample: TelemetrySample { selectedReading.sample }
    public var status: LinkStatus { selectedReading.status }
    public var reason: String? { selectedReading.reason }
    public var cpuHistory: [Double] { selectedReading.cpuHistory }

    public func start() {
        discoverer.start { [weak self] devices in
            guard let self else { return }
            self.store.merge(discovered: devices)
            for device in devices where self.readings[device.id] == nil {
                self.readings[device.id] = DeviceReading(device: device)
            }
        }
        refreshTask?.cancel()
        refreshTask = Task { [weak self] in
            guard let self else { return }
            while Task.isCancelled == false {
                await self.refresh()
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    public func stop() {
        refreshTask?.cancel()
        refreshTask = nil
        discoverer.stop()
    }

    public func refresh() async {
        let devices = Array(store.devices.prefix(8))
        var outcomes: [DeviceFetchOutcome] = []

        await withTaskGroup(of: DeviceFetchOutcome.self) { group in
            for device in devices {
                guard device.source != .localMac, let url = device.statURL else {
                    outcomes.append(DeviceFetchOutcome(deviceID: device.id, sample: nil, failed: false))
                    continue
                }
                let fetcher = self.fetcher
                group.addTask {
                    do {
                        return DeviceFetchOutcome(
                            deviceID: device.id,
                            sample: try await fetcher.fetch(from: url),
                            failed: false
                        )
                    } catch {
                        return DeviceFetchOutcome(deviceID: device.id, sample: nil, failed: true)
                    }
                }
            }
            for await outcome in group {
                outcomes.append(outcome)
            }
        }

        let timestamp = now()
        for device in devices {
            let outcome = outcomes.first { $0.deviceID == device.id }
            var reading = readings[device.id] ?? DeviceReading(device: device)
            if device.source == .localMac {
                reading.status = .waiting
                reading.reason = "Built-in placeholder"
            } else if let sample = outcome?.sample {
                let previous = reading.cpuHistory
                reading.sample = sample
                reading.status = .online
                reading.reason = nil
                reading.receivedAt = timestamp
                if let cpu = sample.cpu {
                    var history = previous
                    history.append(Double(cpu))
                    if history.count > 32 { history.removeFirst(history.count - 32) }
                    reading.cpuHistory = history
                }
            } else if outcome?.failed == true {
                reading.status = Freshness.status(
                    ageMilliseconds: Freshness.ageMilliseconds(from: reading.receivedAt, now: timestamp)
                )
                reading.reason = "Agent unreachable"
            }
            readings[device.id] = reading
        }
        writeSnapshot()
    }

    public func writeSnapshot() {
        let reading = selectedReading
        let snapshot = WidgetSnapshot(
            writtenAt: now(),
            deviceID: reading.device.id,
            deviceName: reading.device.name,
            sample: reading.sample,
            status: reading.status
        )
        try? snapshotStore.save(snapshot)
    }
}

private struct DeviceFetchOutcome: Sendable {
    let deviceID: String
    let sample: TelemetrySample?
    let failed: Bool
}
