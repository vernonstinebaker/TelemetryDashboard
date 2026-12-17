import Foundation
import TelemetryAgentCore

@main
struct TelemetryAgent {
    static func main() {
        do {
            try run()
        } catch {
            FileHandle.standardError.write(Data("telemetry-agent: \(error)\n".utf8))
            exit(2)
        }
    }

    private static func run() throws {
        var config = try AgentConfiguration.parse(Array(CommandLine.arguments.dropFirst()))
        if config.instanceID == nil {
            config.instanceID = AgentIdentity.loadOrCreate()
        }
        guard let instanceID = config.instanceID, instanceID.utf8.count <= 64 else {
            throw AgentConfiguration.ParseError.invalidName
        }

        let cache = SampleCache(sampler: MacSystemSampler())
        let server = try AgentServer(
            port: config.port,
            bindAddress: config.bindAddress,
            instanceID: instanceID,
            provider: { cache.current() }
        )
        server.start()

        var discovery: AgentDiscovery?
        if config.advertise {
            discovery = AgentDiscovery(name: config.name, port: Int(config.port), instanceID: instanceID)
            discovery?.publish()
        }

        let interrupt = DispatchSource.makeSignalSource(signal: SIGINT, queue: .main)
        let terminate = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        interrupt.setEventHandler { server.stop(); discovery?.stop(); exit(0) }
        terminate.setEventHandler { server.stop(); discovery?.stop(); exit(0) }
        interrupt.resume()
        terminate.resume()
        withExtendedLifetime(interrupt) {}

        FileHandle.standardError.write(Data(
            "telemetry-agent listening on \(config.bindAddress):\(config.port), advertise=\(config.advertise)\n".utf8
        ))
        RunLoop.main.run()
    }
}
