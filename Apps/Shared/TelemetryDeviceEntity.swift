import AppIntents
import Foundation

/// Identifiers here are a public contract: saved Shortcuts replay them, so a
/// discovered device's service name is used rather than a DHCP address.
public struct TelemetryDeviceEntity: AppEntity {
    public let id: String
    public let name: String
    public let endpoint: String?

    public static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Telemetry Device")
    public static var defaultQuery: TelemetryDeviceQuery { TelemetryDeviceQuery() }

    public init(id: String, name: String, endpoint: String?) {
        self.id = id
        self.name = name
        self.endpoint = endpoint
    }

    public var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)")
    }
}
