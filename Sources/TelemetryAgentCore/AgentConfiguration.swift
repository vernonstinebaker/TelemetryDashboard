import Foundation

public struct AgentConfiguration: Sendable, Equatable {
    public var port: UInt16
    public var bindAddress: String
    public var name: String
    public var advertise: Bool
    public var instanceID: String?

    public init(
        port: UInt16 = 5_280,
        bindAddress: String = "127.0.0.1",
        name: String = "Telemetry",
        advertise: Bool = false,
        instanceID: String? = nil
    ) {
        self.port = port
        self.bindAddress = bindAddress
        self.name = name
        self.advertise = advertise
        self.instanceID = instanceID
    }

    public enum ParseError: Error, Equatable, Sendable {
        case unknownOption(String)
        case missingValue(String)
        case invalidPort
        case invalidName
        case invalidAddress
    }

    /// Strict, bounded CLI parsing. There are no secrets and no shell/path
    /// arguments: the agent never accepts credentials.
    public static func parse(_ arguments: [String]) throws -> AgentConfiguration {
        var config = AgentConfiguration()
        var index = 0
        while index < arguments.count {
            let option = arguments[index]
            func value() throws -> String {
                guard index + 1 < arguments.count else { throw ParseError.missingValue(option) }
                index += 1
                return arguments[index]
            }
            switch option {
            case "--port":
                let raw = try value()
                guard let port = UInt16(raw), port > 0 else { throw ParseError.invalidPort }
                config.port = port
            case "--bind":
                let raw = try value()
                guard raw.isEmpty == false, raw.utf8.count <= 45 else { throw ParseError.invalidAddress }
                config.bindAddress = raw
            case "--name":
                let raw = try value()
                guard raw.isEmpty == false, raw.utf8.count <= 40 else { throw ParseError.invalidName }
                config.name = raw
            case "--advertise":
                config.advertise = true
            case "--no-advertise":
                config.advertise = false
            case "--id":
                config.instanceID = try value()
            default:
                throw ParseError.unknownOption(option)
            }
            index += 1
        }
        return config
    }
}

public enum AgentIdentity {
    public static func loadOrCreate(fileManager: FileManager = .default) -> String {
        let directory = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first ?? fileManager.temporaryDirectory
        let folder = directory.appendingPathComponent("TelemetryAgent", isDirectory: true)
        let file = folder.appendingPathComponent("instance-id.txt", isDirectory: false)
        if let data = try? Data(contentsOf: file),
           let id = String(data: data, encoding: .utf8),
           id.isEmpty == false, id.utf8.count <= 64 {
            return id
        }
        let id = UUID().uuidString
        try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        try? Data(id.utf8).write(to: file, options: [.atomic])
        return id
    }
}
