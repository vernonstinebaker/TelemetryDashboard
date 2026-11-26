import Foundation
import Observation
import TelemetryDashboardKit

@MainActor
@Observable
public final class DashboardModel {
    public private(set) var sample = TelemetrySample()
    public private(set) var status: LinkStatus = .waiting
    public private(set) var reason: String? = "Waiting for telemetry"
    public private(set) var isRefreshing = false
    public let store: DeviceStore

    private let fetcher: any SparkFetching
    private let sampler: any MacMetricsSampling
    private let discoverer: any DeviceDiscovering
    private let snapshotStore: WidgetSnapshotStore
    private let now: () -> Date
    private var receivedAt: Date?
    private var refreshTask: Task<Void, Never>?

    public init(
        store: DeviceStore = DeviceStore(),
        fetcher: any SparkFetching = URLSessionSparkFetcher(),
        sampler: any MacMetricsSampling = UnavailableMacSampler(),
        discoverer: any DeviceDiscovering = BonjourDeviceDiscoverer(),
        snapshotDirectory: URL? = AppIdentity.directory(),
        now: @escaping () -> Date = Date.init
    ) {
        self.store = store
        self.fetcher = fetcher
        self.sampler = sampler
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
        let result: TelemetrySample
        var didReceive = false
        if selected?.source == .localMac {
            result = sampler.sample(now: now())
            reason = nil
            didReceive = true
        } else if let url = selected?.statURL {
            do {
                result = try await fetcher.fetch(from: url)
                reason = nil
                didReceive = true
            } catch {
                reason = "Spark unreachable"
                result = sample
            }
        } else {
            result = sample
            reason = "No source selected"
        }

        sample = result
        if didReceive { receivedAt = now() }
        if selected?.source == .localMac {
            status = .online
        } else {
            status = Freshness.status(ageMilliseconds: Freshness.ageMilliseconds(from: receivedAt, now: now()))
        }
        writeSnapshot()
        return result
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

/// iOS has no supported local Mac sampler; the local source is macOS-only.
@MainActor public struct UnavailableMacSampler: MacMetricsSampling {
    public init() {}
    public func sample(now: Date) -> TelemetrySample { TelemetrySample() }
}
