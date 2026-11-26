import Foundation
import Testing
import TelemetryDashboardKit
@testable import TelemetryAgentCore

@Suite struct AgentHTTPTests {
    @Test func parsesStatV2AndHealth() throws {
        let v2 = try AgentHTTP.parse(requestLine: "GET /stat?v=2 HTTP/1.1")
        #expect(v2.kind == .stat(2))
        #expect(v2.headOnly == false)
        let health = try AgentHTTP.parse(requestLine: "HEAD /healthz HTTP/1.1")
        #expect(health.kind == .health)
        #expect(health.headOnly == true)
    }

    @Test func protocolVersionUsesLastV() throws {
        #expect(try AgentHTTP.parse(requestLine: "GET /stat?v=1&v=2 HTTP/1.1").kind == .stat(2))
        #expect(try AgentHTTP.parse(requestLine: "GET /stat?v=9 HTTP/1.1").kind == .stat(2))
        #expect(try AgentHTTP.parse(requestLine: "GET /stat?v=bad HTTP/1.1").kind == .stat(1))
    }

    @Test func rejectsBadRequests() {
        #expect(throws: AgentRequestError.self) {
            try AgentHTTP.parse(requestLine: "POST /stat HTTP/1.1")
        }
        #expect(throws: AgentRequestError.self) {
            try AgentHTTP.parse(requestLine: "GET /other HTTP/1.1")
        }
        #expect(throws: AgentRequestError.self) {
            try AgentHTTP.parse(requestLine: "GET " + String(repeating: "x", count: 3_000) + " HTTP/1.1")
        }
    }

    @Test func emitsV1AndV2Lines() throws {
        let sample = TelemetrySample(cpu: 7, gpu: 91, host: "spark-1a2b")
        let v1 = AgentHTTP.response(
            for: AgentRequest(kind: .stat(1), headOnly: false),
            sample: sample,
            ageSeconds: 0,
            instanceID: "id"
        )
        #expect(v1.status == 200)
        #expect(v1.body == "stat 7 91 - - - - - spark-1a2b\n")
        let v2 = AgentHTTP.response(
            for: AgentRequest(kind: .stat(2), headOnly: false),
            sample: sample,
            ageSeconds: 0,
            instanceID: "id"
        )
        #expect(v2.body == "stat 7 91 - - - - - spark-1a2b - -\n")
    }

    @Test func healthNeverCarriesSecrets() throws {
        let sample = TelemetrySample(cpu: 7, host: "mac-mini")
        let response = AgentHTTP.response(
            for: AgentRequest(kind: .health, headOnly: false),
            sample: sample,
            ageSeconds: 0.25,
            instanceID: "instance-1"
        )
        #expect(response.status == 200)
        #expect(response.body.contains("instance-1"))
        #expect(response.body.contains("mac-mini"))
        #expect(response.body.contains("password") == false)
    }
}
