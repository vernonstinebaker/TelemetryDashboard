import Foundation
import Testing
@testable import TelemetryAgentCore

@Suite struct AgentConfigurationTests {
    @Test func defaultsAreLoopbackAndSilent() {
        let config = try? AgentConfiguration.parse([])
        #expect(config?.port == 5_280)
        #expect(config?.bindAddress == "127.0.0.1")
        #expect(config?.advertise == false)
    }

    @Test func explicitLanBindEnablesAdvertisement() throws {
        let config = try AgentConfiguration.parse([
            "--port", "9123", "--bind", "192.168.1.20", "--advertise", "--name", "Mac mini"
        ])
        #expect(config.port == 9_123)
        #expect(config.bindAddress == "192.168.1.20")
        #expect(config.advertise == true)
        #expect(config.name == "Mac mini")
    }

    @Test func rejectsInvalidInput() {
        #expect(throws: AgentConfiguration.ParseError.self) {
            try AgentConfiguration.parse(["--port", "0"])
        }
        #expect(throws: AgentConfiguration.ParseError.self) {
            try AgentConfiguration.parse(["--bind", ""])
        }
        #expect(throws: AgentConfiguration.ParseError.self) {
            try AgentConfiguration.parse(["--password", "secret"])
        }
        #expect(throws: AgentConfiguration.ParseError.self) {
            try AgentConfiguration.parse(["--port"])
        }
    }
}
