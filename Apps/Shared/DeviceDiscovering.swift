import Foundation
import TelemetryDashboardKit

public protocol DeviceDiscovering: AnyObject {
    func start(handler: @escaping @MainActor ([DeviceDescriptor]) -> Void)
    func stop()
}

/// Bonjour browser/resolver for the dedicated Spark service type. Discovery is
/// read-only: the only thing the app ever sends to a discovered host is a GET
/// of `/stat?v=2`. Malformed TXT records and endpoints are ignored.
public final class BonjourDeviceDiscoverer: NSObject, DeviceDiscovering, @unchecked Sendable {
    private let browser = NetServiceBrowser()
    private var services: [NetService] = []
    private var handler: (@MainActor ([DeviceDescriptor]) -> Void)?
    private var found: [String: DeviceDescriptor] = [:]

    public override init() {
        super.init()
        browser.delegate = self
    }

    public func start(handler: @escaping @MainActor ([DeviceDescriptor]) -> Void) {
        self.handler = handler
        browser.searchForServices(ofType: AppIdentity.serviceType, inDomain: "local.")
    }

    public func stop() {
        browser.stop()
        services.removeAll()
        handler = nil
    }

    /// Pure validation of one resolved service. Kept separate so hostile names,
    /// ports and TXT records can be exercised without a live network.
    public static func device(
        name: String,
        host: String,
        port: Int,
        txt: [String: String]
    ) -> DeviceDescriptor? {
        guard name.isEmpty == false, name.utf8.count <= 64 else { return nil }
        guard host.isEmpty == false else { return nil }
        guard (1...65_535).contains(port) else { return nil }
        guard txt.count <= 8 else { return nil }
        guard txt.allSatisfy({
            $0.key.utf8.count <= 32 && $0.value.utf8.count <= 128
        }) else { return nil }
        var components = URLComponents()
        components.scheme = "http"
        components.host = host
        components.port = port
        guard let url = components.url else { return nil }
        let source: TelemetrySource = txt["kind"] == "mac" ? .localAgent : .sparkWiFi
        return DeviceDescriptor.make(serviceName: name, endpoint: url, displayName: name, source: source)
    }

    private func publish() {
        let devices = Array(found.values)
        Task { @MainActor [weak self] in
            self?.handler?(devices)
        }
    }
}

extension BonjourDeviceDiscoverer: NetServiceBrowserDelegate {
    public func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {
        service.delegate = self
        services.append(service)
        service.resolve(withTimeout: 2.5)
    }

    public func netServiceBrowser(_ browser: NetServiceBrowser, didRemove service: NetService, moreComing: Bool) {
        found.removeValue(forKey: service.name)
        services.removeAll { $0 === service }
        publish()
    }
}

extension BonjourDeviceDiscoverer: NetServiceDelegate {
    public func netServiceDidResolveAddress(_ sender: NetService) {
        let raw = sender.txtRecordData().flatMap { NetService.dictionary(fromTXTRecord: $0) } ?? [:]
        let txt = raw.mapValues { String(decoding: $0, as: UTF8.self) }
        guard let device = Self.device(
            name: sender.name,
            host: sender.hostName ?? "",
            port: sender.port,
            txt: txt
        ) else { return }
        found[device.id] = device
        publish()
    }
}
