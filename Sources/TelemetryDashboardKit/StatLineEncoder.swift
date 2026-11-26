import Foundation

public enum StatEncodeError: Error, Equatable, Sendable {
    case oversized
}

/// Deterministic encoder for the Spark stat line. Unknowns stay `-`; a missing
/// metric is never emitted as a fake zero.
public struct StatLineEncoder: Sendable {
    public init() {}

    public func encode(_ sample: TelemetrySample) throws -> String {
        var tokens: [String] = [
            "stat",
            Self.percent(sample.cpu),
            Self.percent(sample.gpu),
            Self.unsigned(sample.memUsedMB),
            Self.unsigned(sample.memTotalMB),
            Self.temperature(sample.temperatureC),
            Self.unsigned(sample.powerDeciwatts),
            sample.cores.isEmpty ? "-" : sample.cores.map(String.init).joined(separator: ","),
            sample.host ?? "-",
        ]
        if sample.version == .v2 {
            tokens.append(Self.unsigned(sample.gpuMHz.map(UInt32.init)))
            if let stuck = sample.gpuStuck {
                tokens.append(stuck ? "1" : "0")
            } else {
                tokens.append("-")
            }
        }
        let line = tokens.joined(separator: " ")
        guard line.utf8.count <= 255 else { throw StatEncodeError.oversized }
        return line
    }

    private static func percent(_ value: UInt8?) -> String {
        guard let value else { return "-" }
        return String(value)
    }

    private static func unsigned(_ value: UInt32?) -> String {
        guard let value else { return "-" }
        return String(value)
    }

    private static func temperature(_ value: Int16?) -> String {
        guard let value else { return "-" }
        return String(value)
    }
}
