import Foundation
import Testing
import TelemetryDashboardKit
@testable import TelemetryAgentCore

@Suite struct AgentHostNameTests {
    @Test func usesLowercasedLocalHostNameWithLocalSuffix() {
        let name = AgentHostName.resolve(
            localHostName: "Example-Mac",
            systemHostName: "example-mac.tailnet-0000.ts.net"
        )
        #expect(name == "example-mac.local")
    }

    @Test func fallsBackToFirstLabelOfSystemHostName() {
        #expect(AgentHostName.resolve(localHostName: nil, systemHostName: "Mac-Mini.tailnet-0000.ts.net") == "mac-mini.local")
        #expect(AgentHostName.resolve(localHostName: "", systemHostName: "studio") == "studio.local")
        #expect(AgentHostName.resolve(localHostName: nil, systemHostName: "localhost") == nil)
        #expect(AgentHostName.resolve(localHostName: nil, systemHostName: nil) == nil)
    }

    @Test func rejectsNamesClientsWouldNotParse() {
        #expect(AgentHostName.resolve(localHostName: "bad name", systemHostName: nil) == nil)
        #expect(AgentHostName.resolve(localHostName: String(repeating: "a", count: 60), systemHostName: nil) == nil)
    }

    @Test func liveNameIsStableAndParseable() throws {
        let first = AgentHostName.resolve()
        let second = AgentHostName.resolve()
        #expect(first == second)
        let name = try #require(first)
        #expect(name.hasSuffix(".local"))
        #expect(name == name.lowercased())
        let line = try StatLineEncoder().encode(TelemetrySample(host: name))
        #expect(try StatLineParser().parse(line).host == name)
    }

    @Test func samplerServesTheHostItWasGiven() {
        let sampler = MacSystemSampler(host: "fixed-host.local")
        for _ in 0..<3 {
            #expect(sampler.sample(now: Date()).host == "fixed-host.local")
        }
    }
}
