import Foundation
import Observation
import TelemetryDashboardKit

@MainActor
@Observable
public final class DeviceStore {
    public private(set) var devices: [DeviceDescriptor] = []
    public private(set) var selectedID: String = ""

    nonisolated private static let seedVersion = 3

    nonisolated private static var seed: [DeviceDescriptor] {
        #if os(macOS)
        [.localAgent, .spark, .macBookAir]
        #else
        [.spark, .macBookAir]
        #endif
    }

    private let fileURL: URL?

    public init(directory: URL? = DeviceStore.fallbackDirectory()) {
        self.fileURL = directory?.appendingPathComponent("devices.json", isDirectory: false)
        let state = Self.loadState(from: directory)
        if let state, (state.seedVersion ?? 0) >= Self.seedVersion {
            devices = Self.normalized(state.devices)
        } else {
            devices = Self.normalized(Self.seed + (state?.devices ?? []))
        }
        #if os(macOS)
        if devices.contains(where: { $0.id == DeviceDescriptor.localAgent.id }) == false {
            devices.insert(.localAgent, at: 0)
        }
        #endif
        selectedID = state?.selectedID ?? devices.first?.id ?? ""
        if devices.contains(where: { $0.id == selectedID }) == false {
            selectedID = devices.first?.id ?? ""
        }
        save()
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
        devices = Self.normalized(devices + [device])
        save()
    }

    /// Persist a user-defined card order. Unknown ids are ignored; any device
    /// not named in `ids` keeps its relative order at the end.
    public func reorder(_ ids: [String]) {
        let byID = Dictionary(uniqueKeysWithValues: devices.map { ($0.id, $0) })
        var ordered = ids.compactMap { byID[$0] }
        let included = Set(ordered.map(\.id))
        ordered.append(contentsOf: devices.filter { included.contains($0.id) == false })
        devices = ordered
        save()
    }

    public func remove(id: String) {
        devices.removeAll { $0.id == id }
        #if os(macOS)
        if devices.isEmpty { devices = [.localAgent] }
        #endif
        if selectedID == id { selectedID = devices.first?.id ?? "" }
        save()
    }

    public func merge(discovered: [DeviceDescriptor]) {
        let wasOnlyDefaults = devices.allSatisfy {
            $0.id == DeviceDescriptor.localAgent.id || $0.id == DeviceDescriptor.spark.id
        }
        let before = Set(devices.map(\.id))
        devices = Self.normalized(devices + discovered)
        let fresh = devices.filter { before.contains($0.id) == false }
        if wasOnlyDefaults, let first = fresh.first {
            selectedID = first.id
        }
        save()
    }

    /// Drops duplicate ids and duplicate host labels (so the configured carrier
    /// of a host wins over a later Bonjour advertisement), and on macOS drops
    /// this machine's own advertisement because the loopback agent covers it.
    nonisolated private static func normalized(_ input: [DeviceDescriptor]) -> [DeviceDescriptor] {
        var result: [DeviceDescriptor] = []
        var ids = Set<String>()
        var hosts = Set<String>()
        let localHost = hostLabel(ProcessInfo.processInfo.hostName)
        for device in input {
            guard ids.contains(device.id) == false else { continue }
            if let host = hostLabel(device) {
                guard hosts.contains(host) == false else { continue }
                #if os(macOS)
                guard device.id == DeviceDescriptor.localAgent.id || host != localHost else { continue }
                #endif
                hosts.insert(host)
            }
            ids.insert(device.id)
            result.append(device)
        }
        return result
    }

    /// The signed Mac app currently has no App Group in its provisioning
    /// profile, so the group container is unavailable. Fall back to the app's
    /// own Application Support directory rather than losing saved devices.
    nonisolated public static func fallbackDirectory() -> URL? {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        let directory = base?.appendingPathComponent("TelemetryDashboard", isDirectory: true)
        if let directory {
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        }
        return directory
    }

    nonisolated private static func hostLabel(_ value: String) -> String? {
        value.lowercased().split(separator: ".").first.map(String.init)
    }

    nonisolated private static func hostLabel(_ device: DeviceDescriptor) -> String? {
        device.endpoint?.host.flatMap(hostLabel)
    }

    private func save() {
        guard let fileURL else { return }
        let state = SavedDevices(
            selectedID: selectedID,
            devices: devices,
            seedVersion: Self.seedVersion
        )
        guard let data = try? JSONEncoder().encode(state) else { return }
        try? data.write(to: fileURL, options: [.atomic])
    }

    nonisolated public static func loadSharedDevices() -> [DeviceDescriptor] {
        guard let state = loadState(from: fallbackDirectory()) else { return seed }
        return normalized(state.devices)
    }

    nonisolated private static func loadState(from directory: URL?) -> SavedDevices? {
        guard let directory else { return nil }
        let url = directory.appendingPathComponent("devices.json", isDirectory: false)
        guard let data = try? Data(contentsOf: url), data.count <= 8_192 else { return nil }
        return try? JSONDecoder().decode(SavedDevices.self, from: data)
    }
}

private struct SavedDevices: Codable, Sendable {
    var selectedID: String
    var devices: [DeviceDescriptor]
    var seedVersion: Int?
}
