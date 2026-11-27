import Foundation
import TelemetryDashboardKit

/// Publishes the agent over Bonjour for on-LAN discovery only. Bonjour is not
/// expected to cross routers or Tailscale; wide-area clients must configure the
/// agent endpoint explicitly in Settings.
public final class AgentDiscovery: NSObject {
    private let service: NetService

    public init(name: String, port: Int, instanceID: String) {
        let txt: [String: Data] = [
            "proto": Data("2".utf8),
            "version": Data("1.0".utf8),
            "id": Data(instanceID.utf8),
            "kind": Data("mac".utf8),
        ]
        self.service = NetService(
            domain: "local.",
            type: AppIdentity.serviceType,
            name: name,
            port: Int32(port)
        )
        super.init()
        service.setTXTRecord(NetService.data(fromTXTRecord: txt))
    }

    public func publish() {
        service.publish()
    }

    public func stop() {
        service.stop()
    }
}
