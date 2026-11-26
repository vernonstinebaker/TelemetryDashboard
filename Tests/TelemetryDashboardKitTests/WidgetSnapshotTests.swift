import Foundation
import Testing
@testable import TelemetryDashboardKit

@Suite struct WidgetSnapshotTests {
    private func temporaryDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("telemetry-snapshot-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test func snapshotRoundTrip() throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = WidgetSnapshotStore(directory: directory)
        let sample = TelemetrySample(cpu: 42, gpu: nil, host: "spark-1a2b")
        let snapshot = WidgetSnapshot(
            writtenAt: Date(timeIntervalSince1970: 1_000),
            deviceID: "local-mac",
            deviceName: "This Mac",
            sample: sample,
            status: .online
        )
        try store.save(snapshot)
        #expect(store.load() == snapshot)
    }

    @Test func snapshotRejectsTruncatedJSON() throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = WidgetSnapshotStore(directory: directory)
        try Data("{\"writtenAt\":".utf8).write(to: store.fileURL)
        #expect(store.load() == nil)
    }

    @Test func snapshotPreservesNilMetrics() throws {
        let snapshot = WidgetSnapshot(
            writtenAt: Date(),
            deviceID: "spark",
            deviceName: "Spark",
            sample: TelemetrySample(version: .v2),
            status: .stale
        )
        let data = try JSONEncoder().encode(snapshot)
        let decoded = try JSONDecoder().decode(WidgetSnapshot.self, from: data)
        #expect(decoded.sample.cpu == nil)
        #expect(decoded.sample.gpuMHz == nil)
        #expect(decoded.sample.cores.isEmpty)
    }

    @Test func missingFileLoadsNil() throws {
        let directory = try temporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        #expect(WidgetSnapshotStore(directory: directory).load() == nil)
    }
}
