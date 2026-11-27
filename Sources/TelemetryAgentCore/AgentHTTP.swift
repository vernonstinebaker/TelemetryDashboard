import Foundation
import TelemetryDashboardKit

public enum AgentRequestError: Error, Equatable, Sendable {
    case malformed
    case oversized
    case unsupportedMethod
}

public struct AgentRequest: Sendable, Equatable {
    public enum Kind: Sendable, Equatable {
        case stat(Int)
        case health
    }

    public let kind: Kind
    public let headOnly: Bool

    public init(kind: Kind, headOnly: Bool) {
        self.kind = kind
        self.headOnly = headOnly
    }
}

public struct AgentResponse: Sendable, Equatable {
    public let status: Int
    public let body: String
    public let contentType: String

    public init(status: Int, body: String, contentType: String = "text/plain; charset=utf-8") {
        self.status = status
        self.body = body
        self.contentType = contentType
    }
}

/// Pure HTTP contract for the lightweight agent. A request line is bounded and
/// parsed without allocating unbounded buffers; the server layer only moves
/// bytes.
public enum AgentHTTP {
    public static let maximumRequestLineBytes = 2_048

    public static func parse(requestLine: String) throws -> AgentRequest {
        guard requestLine.utf8.count <= maximumRequestLineBytes else {
            throw AgentRequestError.oversized
        }
        let parts = requestLine.split(separator: " ", omittingEmptySubsequences: true)
        guard parts.count == 3 else { throw AgentRequestError.malformed }
        let method = String(parts[0])
        guard method == "GET" || method == "HEAD" else {
            throw AgentRequestError.unsupportedMethod
        }
        let target = String(parts[1])
        guard parts[2].hasPrefix("HTTP/1.") else { throw AgentRequestError.malformed }

        let url = URL(string: target)
        let path = url?.path ?? target
        let kind: AgentRequest.Kind
        switch path {
        case "/healthz":
            kind = .health
        case "/stat":
            kind = .stat(protocolVersion(target))
        default:
            throw AgentRequestError.malformed
        }
        return AgentRequest(kind: kind, headOnly: method == "HEAD")
    }

    private static func protocolVersion(_ target: String) -> Int {
        guard let query = target.split(separator: "?", maxSplits: 1).dropFirst().first else { return 1 }
        var version = 1
        for pair in query.split(separator: "&") {
            let parts = pair.split(separator: "=", maxSplits: 1)
            guard parts.count == 2, parts[0] == "v" else { continue }
            let value = String(parts[1])
            guard value.isEmpty == false, value.utf8.allSatisfy({ $0 >= 48 && $0 <= 57 }) else { continue }
            version = min(2, max(1, Int(value) ?? 1))
        }
        return version
    }

    public static func response(
        for request: AgentRequest,
        sample: TelemetrySample,
        ageSeconds: Double,
        instanceID: String
    ) -> AgentResponse {
        switch request.kind {
        case let .stat(version):
            var line = sample
            line.version = version == 2 ? .v2 : .v1
            do {
                let encoded = try StatLineEncoder().encode(line)
                return AgentResponse(status: 200, body: encoded + "\n")
            } catch {
                return AgentResponse(status: 503, body: "stale\n")
            }
        case .health:
            let health = AgentHealth(
                version: "1.0",
                age_s: ageSeconds,
                host: sample.host,
                cpu: sample.cpu,
                gpu: sample.gpu,
                instance: instanceID,
                note: "package power needs a privileged SMC helper; GPU, temperature and per-core CPU are live"
            )
            guard let data = try? JSONEncoder().encode(health),
                  let text = String(data: data, encoding: .utf8) else {
                return AgentResponse(status: 500, body: "error\n")
            }
            return AgentResponse(status: 200, body: text + "\n", contentType: "application/json")
        }
    }
}

public struct AgentHealth: Codable, Sendable, Equatable {
    public var version: String
    public var age_s: Double
    public var host: String?
    public var cpu: UInt8?
    public var gpu: UInt8?
    public var instance: String
    public var note: String
}
