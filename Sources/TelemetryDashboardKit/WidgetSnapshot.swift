import Foundation

/// Bounded snapshot passed to WidgetKit through an App Group. Widgets never
/// fetch; they only decode this value.
public struct WidgetSnapshot: Codable, Sendable, Equatable {
    public var writtenAt: Date
    public var deviceID: String
    public var deviceName: String
    public var sample: TelemetrySample
    public var status: LinkStatus

    public init(
        writtenAt: Date,
        deviceID: String,
        deviceName: String,
        sample: TelemetrySample,
        status: LinkStatus
    ) {
        self.writtenAt = writtenAt
        self.deviceID = deviceID
        self.deviceName = deviceName
        self.sample = sample
        self.status = status
    }
}

public struct WidgetSnapshotStore: Sendable {
    public static let maximumBytes = 8_192
    public static let defaultFileName = "spark-widget-snapshot.json"

    public let directory: URL
    public let fileName: String

    public init(directory: URL, fileName: String = Self.defaultFileName) {
        self.directory = directory
        self.fileName = fileName
    }

    public static func appGroupDirectory() -> URL? {
        FileManager.default.containerURL(
            forSecurityApplicationGroupIdentifier: "group.plus.agility.TelemetryDashboard"
        )
    }

    public var fileURL: URL {
        directory.appendingPathComponent(fileName, isDirectory: false)
    }

    public func load() -> WidgetSnapshot? {
        guard let data = try? Data(contentsOf: fileURL), data.isEmpty == false else { return nil }
        guard data.count <= Self.maximumBytes else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }

    public func save(_ snapshot: WidgetSnapshot) throws {
        let data = try JSONEncoder().encode(snapshot)
        guard data.count <= Self.maximumBytes else { throw WidgetSnapshotError.oversized }
        try data.write(to: fileURL, options: [.atomic])
    }
}

public enum WidgetSnapshotError: Error, Equatable, Sendable {
    case oversized
}
