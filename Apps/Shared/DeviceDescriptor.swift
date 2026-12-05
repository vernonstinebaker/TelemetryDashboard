import Foundation
import TelemetryDashboardKit


/// A selectable telemetry source. `id` is a stable service instance name for
/// discovered hosts and a fixed identifier for this Mac; it is never an IP.
public struct DeviceDescriptor: Codable, Sendable, Equatable, Identifiable {
    public let id: String
    public let name: String
    public let endpoint: URL?
    public let source: TelemetrySource

    public init(id: String, name: String, endpoint: URL?, source: TelemetrySource) {
        self.id = id
        self.name = name
        self.endpoint = endpoint
        self.source = source
    }

    public static let localMac = DeviceDescriptor(
        id: AppIdentity.localMacID,
        name: "This Mac (built-in)",
        endpoint: nil,
        source: .localMac
    )

    /// Default local agent endpoint. The standalone Swift agent listens on
    /// loopback by default, so the view attaches without Bonjour or settings.
    public static let localAgent = DeviceDescriptor(
        id: "configured-127.0.0.1-5280",
        name: "This Mac",
        endpoint: URL(string: "http://127.0.0.1:5280"),
        source: .localAgent
    )

    /// The other Mac on the tailnet/LAN. Bonjour will replace this with the
    /// discovered service when Local Network permission is available.
    public static let macBookAir = DeviceDescriptor(
        id: "configured-example-air-5280",
        name: "example-air",
        endpoint: URL(string: "http://example-air:5280"),
        source: .sparkWiFi
    )

    /// The Rust agent on Spark, reached over the tailnet.
    public static let spark = DeviceDescriptor(
        id: "configured-example-spark-8787",
        name: "example-spark",
        endpoint: URL(string: "http://example-spark:8787"),
        source: .sparkWiFi
    )

    /// Rejects malformed or hostile discovery data rather than guessing.
    public static func make(
        serviceName: String,
        endpoint: URL,
        displayName: String? = nil,
        source: TelemetrySource = .sparkWiFi
    ) -> DeviceDescriptor? {
        guard serviceName.isEmpty == false, serviceName.utf8.count <= 64 else { return nil }
        guard endpoint.scheme?.lowercased() == "http" else { return nil }
        guard let host = endpoint.host, host.isEmpty == false else { return nil }
        if let port = endpoint.port, (1...65_535).contains(port) == false { return nil }
        let rawName = displayName ?? serviceName
        let clean = String(rawName.unicodeScalars.filter { $0.value >= 0x20 && $0.value != 0x7F })
        guard clean.isEmpty == false, clean.utf8.count <= 40 else { return nil }
        return DeviceDescriptor(
            id: serviceName,
            name: clean,
            endpoint: endpoint,
            source: source
        )
    }

    /// Manually configured endpoint, e.g. a Tailscale MagicDNS name or a
    /// routable IP. Bonjour is not needed for this path.
    public static func configured(name: String, host: String, port: Int) -> DeviceDescriptor? {
        guard name.isEmpty == false, name.utf8.count <= 40 else { return nil }
        guard host.isEmpty == false, host.utf8.count <= 253 else { return nil }
        guard (1...65_535).contains(port) else { return nil }
        var components = URLComponents()
        components.scheme = "http"
        components.host = host
        components.port = port
        guard let url = components.url else { return nil }
        return DeviceDescriptor(
            id: "configured-\(host)-\(port)",
            name: name,
            endpoint: url,
            source: .sparkWiFi
        )
    }

    public var statURL: URL? {
        endpoint.flatMap { URL(string: AppIdentity.statPath, relativeTo: $0)?.absoluteURL }
    }
}
