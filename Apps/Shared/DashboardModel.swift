import Foundation
import Observation
import TelemetryDashboardKit

/// The dashboard is a view only: it never samples. Data arrives from a local
/// agent (Bonjour-discovered) or from a manually configured remote endpoint.
@MainActor
@Observable
public final class DashboardModel {
    public private(set) var sample = TelemetrySample()
    public private(set) var status: LinkStatus = .waiting
    public private(set) var reason: String? = "Waiting for an agent"
    public private(set) var isRefreshing = false
    public private(set) var cpuHistory: [Double] = []
    public let store: DeviceStore

    private let fetcher: any SparkFetching
    private let discoverer: any DeviceDiscovering
    private let snapshotStore: WidgetSnapshotStore
    private let now: () -> Date
    private var receivedAt: Date?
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

    public func start() {
        discoverer.start { [weak self] devices in
            guard let self else { return }
            self.store.merge(discovered: devices)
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

    @discardableResult
    public func refresh() async -> TelemetrySample {
        guard isRefreshing == false else { return sample }
        isRefreshing = true
        defer { isRefreshing = false }

        let selected = store.selected
        var didReceive = false
        if selected?.source == .localMac {
            reason = "Run telemetry-agent or add an agent in Settings"
            status = .waiting
            writeSnapshot()
            return sample
        }
        if let url = selected?.statURL {
            do {
                sample = try await fetcher.fetch(from: url)
                reason = nil
                didReceive = true
            } catch {
                reason = "Agent unreachable"
            }
        } else {
            reason = "No agent selected"
        }
        if didReceive {
            receivedAt = now()
            if let cpu = sample.cpu {
                cpuHistory.append(Double(cpu))
                if cpuHistory.count > 32 { cpuHistory.removeFirst(cpuHistory.count - 32) }
            }
        }
        status = Freshness.status(ageMilliseconds: Freshness.ageMilliseconds(from: receivedAt, now: now()))
        writeSnapshot()
        return sample
    }

    public func writeSnapshot() {
        let device = store.selected ?? .localMac
        let snapshot = WidgetSnapshot(
            writtenAt: now(),
            deviceID: device.id,
            deviceName: device.name,
            sample: sample,
            status: status
        )
        try? snapshotStore.save(snapshot)
    }
}
