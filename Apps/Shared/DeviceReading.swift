import Foundation
import TelemetryDashboardKit

/// Per-device live state. The dashboard shows one card per device, so each
/// reading owns its own sample, freshness and history.
public struct DeviceReading: Identifiable, Sendable, Equatable {
    public let device: DeviceDescriptor
    public var sample: TelemetrySample
    public var status: LinkStatus
    public var reason: String?
    public var receivedAt: Date?
    public var cpuHistory: [Double]
    public var isRefreshing: Bool

    public var id: String { device.id }

    public init(
        device: DeviceDescriptor,
        sample: TelemetrySample = TelemetrySample(),
        status: LinkStatus = .waiting,
        reason: String? = nil,
        receivedAt: Date? = nil,
        cpuHistory: [Double] = [],
        isRefreshing: Bool = false
    ) {
        self.device = device
        self.sample = sample
        self.status = status
        self.reason = reason
        self.receivedAt = receivedAt
        self.cpuHistory = cpuHistory
        self.isRefreshing = isRefreshing
    }

    public var statusDetail: String {
        switch status {
        case .online:
            switch device.source {
            case .localAgent: return "local"
            case .sparkUSB: return "via USB"
            case .sparkWiFi: return "via Wi-Fi"
            case .localMac, .unknown: return "online"
            }
        case .stale:
            return "stale"
        case .waiting:
            return reason ?? "waiting"
        }
    }
}
