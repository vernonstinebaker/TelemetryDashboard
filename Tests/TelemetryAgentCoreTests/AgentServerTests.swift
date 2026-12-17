import Foundation
import Network
import Testing
import TelemetryDashboardKit
@testable import TelemetryAgentCore

@Suite struct AgentServerTests {
    private static let sample = TelemetrySample(cpu: 12, gpu: 34, cores: [1, 2], host: "test.local")

    @Test func servesRequestsAndReleasesEveryConnection() async throws {
        let (server, port) = try await Self.startServer(ageSeconds: 0.4)
        defer { server.stop() }

        for _ in 0..<25 {
            let (body, status) = try await Self.get(port: port, path: "/stat?v=2")
            #expect(status == 200)
            #expect(body == "stat 12 34 - - - - 1,2 test.local - -\n")
        }
        let (health, status) = try await Self.get(port: port, path: "/healthz")
        #expect(status == 200)
        let decoded = try JSONDecoder().decode(AgentHealth.self, from: Data(health.utf8))
        #expect(decoded.age_s == 0.4)
        #expect(decoded.host == "test.local")

        #expect(try await Self.eventually { server.openConnectionCount == 0 })
    }

    @Test func idleConnectionIsClosedAtDeadline() async throws {
        let (server, port) = try await Self.startServer(requestTimeout: 0.3)
        defer { server.stop() }

        let client = NWConnection(
            host: "127.0.0.1",
            port: try #require(NWEndpoint.Port(rawValue: port)),
            using: .tcp
        )
        client.start(queue: DispatchQueue(label: "idle-client"))
        defer { client.cancel() }

        #expect(try await Self.eventually { server.openConnectionCount == 1 })
        #expect(try await Self.eventually { server.openConnectionCount == 0 })
    }

    private static func startServer(
        requestTimeout: TimeInterval = 5,
        ageSeconds: TimeInterval = 0
    ) async throws -> (AgentServer, UInt16) {
        let server = try AgentServer(
            port: 0,
            bindAddress: "127.0.0.1",
            instanceID: "test-instance",
            requestTimeout: requestTimeout,
            provider: { (sample, ageSeconds) }
        )
        server.start()
        _ = try await eventually { server.port.map { $0 != 0 } ?? false }
        return (server, try #require(server.port))
    }

    private static func get(port: UInt16, path: String) async throws -> (String, Int) {
        let url = try #require(URL(string: "http://127.0.0.1:\(port)\(path)"))
        let (data, response) = try await URLSession.shared.data(from: url)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        return (String(decoding: data, as: UTF8.self), status)
    }

    private static func eventually(
        timeout: TimeInterval = 3,
        _ condition: () -> Bool
    ) async throws -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            try await Task.sleep(for: .milliseconds(20))
        }
        return condition()
    }
}
