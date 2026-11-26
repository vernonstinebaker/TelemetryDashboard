import Foundation

/// One bounded telemetry observation. Optional metrics stay `nil` when the
/// upstream line carries `-`; they are never coerced to zero.
public struct TelemetrySample: Sendable, Equatable, Codable {
    public var version: SparkProtocolVersion
    public var cpu: UInt8?
    public var gpu: UInt8?
    public var memUsedMB: UInt32?
    public var memTotalMB: UInt32?
    public var temperatureC: Int16?
    public var powerDeciwatts: UInt32?
    public var cores: [UInt8]
    public var host: String?
    public var gpuMHz: UInt16?
    public var gpuStuck: Bool?

    public init(
        version: SparkProtocolVersion = .v2,
        cpu: UInt8? = nil,
        gpu: UInt8? = nil,
        memUsedMB: UInt32? = nil,
        memTotalMB: UInt32? = nil,
        temperatureC: Int16? = nil,
        powerDeciwatts: UInt32? = nil,
        cores: [UInt8] = [],
        host: String? = nil,
        gpuMHz: UInt16? = nil,
        gpuStuck: Bool? = nil
    ) {
        self.version = version
        self.cpu = cpu
        self.gpu = gpu
        self.memUsedMB = memUsedMB
        self.memTotalMB = memTotalMB
        self.temperatureC = temperatureC
        self.powerDeciwatts = powerDeciwatts
        self.cores = Array(cores.prefix(32))
        self.host = host
        self.gpuMHz = gpuMHz
        self.gpuStuck = gpuStuck
    }
}

public enum SparkProtocolVersion: Int, Sendable, Codable, Equatable {
    case v1 = 1
    case v2 = 2
}
