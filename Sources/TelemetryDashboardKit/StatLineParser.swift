import Foundation

/// Strict, allocation-light decoder for the Spark stat v1/v2 line. The grammar
/// is frozen in Spark's `docs/PROTOCOL.md`; this parser rejects anything else
/// and never substitutes a zero for an unknown value.
public struct StatLineParser: Sendable {
    public init() {}

    public func parse(_ line: String) throws -> TelemetrySample {
        try parse(line[line.startIndex...])
    }

    public func parse(_ line: Substring) throws -> TelemetrySample {
        guard line.utf8.count > 0 else { throw StatParseError.emptyLine }
        guard line.utf8.count <= 255 else { throw StatParseError.oversizedLine }

        let tokens = line.split(separator: " ", omittingEmptySubsequences: false)
        guard tokens.count == 9 || tokens.count == 11, tokens[0] == "stat" else {
            throw StatParseError.wrongTokenCount
        }

        let cpu = try percent(tokens[1], field: "cpu")
        let gpu = try percent(tokens[2], field: "gpu")
        let used = try unsigned(tokens[3], field: "mem_used_mb", max: 2_147_483_647)
        let total = try unsigned(tokens[4], field: "mem_total_mb", max: 2_147_483_647)
        let temp = try temperature(tokens[5])
        let power = try unsigned(tokens[6], field: "power_dw", max: 100_000)
        let cores = try coreList(tokens[7])
        let host = try hostName(tokens[8])

        if tokens.count == 9 {
            return TelemetrySample(
                version: .v1,
                cpu: cpu,
                gpu: gpu,
                memUsedMB: used,
                memTotalMB: total,
                temperatureC: temp,
                powerDeciwatts: power,
                cores: cores,
                host: host
            )
        }

        let mhz = try unsigned(tokens[9], field: "gpu_mhz", max: 10_000).map { UInt16($0) }
        let stuck = try stuckFlag(tokens[10])
        return TelemetrySample(
            version: .v2,
            cpu: cpu,
            gpu: gpu,
            memUsedMB: used,
            memTotalMB: total,
            temperatureC: temp,
            powerDeciwatts: power,
            cores: cores,
            host: host,
            gpuMHz: mhz,
            gpuStuck: stuck
        )
    }

    private func isDigits(_ token: Substring) -> Bool {
        guard token.isEmpty == false else { return false }
        return token.utf8.allSatisfy { $0 >= 48 && $0 <= 57 }
    }

    private func unsigned(_ token: Substring, field: String, max: UInt64) throws -> UInt32? {
        if token == "-" { return nil }
        guard isDigits(token), let value = UInt64(String(token)) else {
            throw StatParseError.invalidNumber(field: field)
        }
        guard value <= max else { throw StatParseError.outOfRange(field: field) }
        return UInt32(value)
    }

    private func percent(_ token: Substring, field: String) throws -> UInt8? {
        guard let value = try unsigned(token, field: field, max: 100) else { return nil }
        return UInt8(value)
    }

    private func temperature(_ token: Substring) throws -> Int16? {
        if token == "-" { return nil }
        var digits = token
        var negative = false
        if token.first == "-" {
            negative = true
            digits = token.dropFirst()
        }
        guard isDigits(digits), let magnitude = UInt32(String(digits)) else {
            throw StatParseError.invalidNumber(field: "temp_c")
        }
        let value = negative ? -Int32(magnitude) : Int32(magnitude)
        guard value >= -50, value <= 150 else {
            throw StatParseError.outOfRange(field: "temp_c")
        }
        return Int16(value)
    }

    private func coreList(_ token: Substring) throws -> [UInt8] {
        if token == "-" { return [] }
        let parts = token.split(separator: ",", omittingEmptySubsequences: false)
        guard parts.isEmpty == false else { throw StatParseError.invalidCoreList }
        var cores: [UInt8] = []
        cores.reserveCapacity(min(parts.count, 32))
        for part in parts {
            guard let value = try percent(part, field: "cores") else {
                throw StatParseError.invalidCoreList
            }
            cores.append(value)
        }
        return Array(cores.prefix(32))
    }

    private func hostName(_ token: Substring) throws -> String? {
        if token == "-" { return nil }
        guard token.utf8.count >= 1, token.utf8.count <= 63 else {
            throw StatParseError.invalidHost
        }
        let allowed = Set(UInt8(ascii: "a")...UInt8(ascii: "z"))
            .union(UInt8(ascii: "A")...UInt8(ascii: "Z"))
            .union(UInt8(ascii: "0")...UInt8(ascii: "9"))
            .union([UInt8(ascii: "-"), UInt8(ascii: "_"), UInt8(ascii: ".")])
        guard token.utf8.allSatisfy({ allowed.contains($0) }) else {
            throw StatParseError.invalidHost
        }
        return String(token)
    }

    private func stuckFlag(_ token: Substring) throws -> Bool? {
        switch token {
        case "-": return nil
        case "0": return false
        case "1": return true
        default: throw StatParseError.invalidStuckFlag
        }
    }
}
