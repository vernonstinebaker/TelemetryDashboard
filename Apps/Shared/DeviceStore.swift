import Foundation
import Observation
import TelemetryDashboardKit

@MainActor
@Observable
public final class DeviceStore {
    public private(set) var devices: [DeviceDescriptor] = [.localAgent, .macBookAir]
    public private(set) var selectedID: String = DeviceDescriptor.localAgent.id

    private let fileURL: URL?

    public init(directory: URL? = AppIdentity.directory()) {
        self.fileURL = directory?.appendingPathComponent("devices.json", isDirectory: false)
        self.devices = Self.load(from: directory)
        if devices.contains(where: { $0.id == selectedID }) == false {
            selectedID = devices.first?.id ?? DeviceDescriptor.localAgent.id
        }
    }

    public var selected: DeviceDescriptor? {
        devices.first { $0.id == selectedID }
    }

    public func select(id: String) {
        guard devices.contains(where: { $0.id == id }) else { return }
        selectedID = id
        save()
    }

    public func add(_ device: DeviceDescriptor) {
        guard device.id.isEmpty == false else { return }
        guard devices.contains(where: { $0.id == device.id }) == false else { return }
        devices.append(device)
        save()
    }

    public func remove(id: String) {
        guard id != AppIdentity.localMacID else { return }
        devices.removeAll { $0.id == id }
        if selectedID == id { selectedID = AppIdentity.localMacID }
        save()
    }

    public func merge(discovered: [DeviceDescriptor]) {
        let wasOnlyLocal = devices.allSatisfy {
            $0.id == AppIdentity.localMacID || $0.id == DeviceDescriptor.localAgent.id || $0.id == DeviceDescriptor.macBookAir.id
        }
        for device in discovered where devices.contains(where: { $0.id == device.id }) == false {
            devices.append(device)
        }
        // Auto-attach to the first discovered agent so the view starts showing
        // data without a manual tap.
        if wasOnlyLocal, let first = discovered.first {
            selectedID = first.id
        }
        save()
    }

    private func save() {
        guard let fileURL else { return }
        let state = SavedDevices(
            selectedID: selectedID,
            devices: devices.filter { $0.id != AppIdentity.localMacID }
        )
        guard let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: fileURL, options: [.atomic])
    }

    nonisolated public static func loadSharedDevices() -> [DeviceDescriptor] {
        load(from: AppIdentity.directory())
    }

    nonisolated private static func load(from directory: URL?) -> [DeviceDescriptor] {
        let defaults = [DeviceDescriptor.localAgent, .macBookAir]
        guard let directory else { return defaults }
        let url = directory.appendingPathComponent("devices.json", isDirectory: false)
        guard let data = try? Data(contentsOf: url), data.count <= 8_192 else { return defaults }
        guard let state = try? JSONDecoder().decode(SavedDevices.self, from: data) else { return defaults }
        return defaults + state.devices
    }
}

private struct SavedDevices: Codable, Sendable {
    var selectedID: String
    var devices: [DeviceDescriptor]
}
