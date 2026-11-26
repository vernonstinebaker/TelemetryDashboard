import AppIntents
import Foundation

public struct TelemetryDeviceQuery: EntityQuery {
    public init() {}

    public func entities(for identifiers: [String]) async throws -> [TelemetryDeviceEntity] {
        DeviceStore.loadSharedDevices()
            .filter { identifiers.contains($0.id) }
            .map(Self.entity)
    }

    public func suggestedEntities() async throws -> [TelemetryDeviceEntity] {
        DeviceStore.loadSharedDevices().map(Self.entity)
    }

    private static func entity(_ device: DeviceDescriptor) -> TelemetryDeviceEntity {
        TelemetryDeviceEntity(
            id: device.id,
            name: device.name,
            endpoint: device.endpoint?.absoluteString
        )
    }
}
