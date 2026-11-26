import Foundation
import Network
import TelemetryDashboardKit

/// Bounded HTTP/1.1 server for one stat feed. Only GET/HEAD are accepted, one
/// request per connection, with a small request-line cap and no request body.
public final class AgentServer: @unchecked Sendable {
    private let listener: NWListener
    private let queue = DispatchQueue(label: "telemetry-agent.listener")
    private let provider: @MainActor () -> TelemetrySample
    private let instanceID: String
    private let now: () -> Date

    public init(
        port: UInt16,
        bindAddress: String? = nil,
        instanceID: String,
        provider: @escaping @MainActor () -> TelemetrySample,
        now: @escaping () -> Date = Date.init
    ) throws {
        let parameters = NWParameters.tcp
        parameters.allowLocalEndpointReuse = true
        let listenerPort: NWEndpoint.Port
        if let bindAddress, bindAddress.isEmpty == false {
            parameters.requiredLocalEndpoint = NWEndpoint.hostPort(
                host: NWEndpoint.Host(bindAddress),
                port: NWEndpoint.Port(integerLiteral: port)
            )
            listenerPort = .any
        } else {
            listenerPort = NWEndpoint.Port(integerLiteral: port)
        }
        self.listener = try NWListener(using: parameters, on: listenerPort)
        self.provider = provider
        self.instanceID = instanceID
        self.now = now
    }

    public func start() {
        listener.stateUpdateHandler = { state in
            switch state {
            case .ready:
                FileHandle.standardError.write(Data("telemetry-agent listener ready\n".utf8))
            case let .failed(error):
                FileHandle.standardError.write(Data("telemetry-agent listener failed: \(error)\n".utf8))
            case let .waiting(error):
                FileHandle.standardError.write(Data("telemetry-agent listener waiting: \(error)\n".utf8))
            default:
                break
            }
        }
        listener.newConnectionHandler = { [weak self] connection in
            guard let self else { return }
            _ = AgentConnection(
                connection: connection,
                provider: self.provider,
                instanceID: self.instanceID,
                now: self.now
            )
        }
        listener.start(queue: queue)
    }

    public func stop() {
        listener.cancel()
    }
}

private final class AgentConnection: @unchecked Sendable {
    private let connection: NWConnection
    private let provider: @MainActor () -> TelemetrySample
    private let instanceID: String
    private let now: () -> Date
    private var buffer = Data()

    init(
        connection: NWConnection,
        provider: @escaping @MainActor () -> TelemetrySample,
        instanceID: String,
        now: @escaping () -> Date
    ) {
        self.connection = connection
        self.provider = provider
        self.instanceID = instanceID
        self.now = now
        connection.start(queue: .global(qos: .utility))
        receive()
    }

    private func receive() {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 4_096) { data, _, isComplete, error in
            if let data { self.buffer.append(data) }
            if let newline = self.buffer.firstIndex(of: 0x0A) {
                self.respond(upTo: newline)
                return
            }
            if self.buffer.count > 8_192 || isComplete || error != nil {
                self.close()
                return
            }
            self.receive()
        }
    }

    private func respond(upTo newline: Data.Index) {
        let lineData = buffer[..<newline]
        buffer.removeSubrange(...newline)
        let line = String(decoding: lineData, as: UTF8.self)

        Task { @MainActor in
            let request: AgentRequest
            do {
                request = try AgentHTTP.parse(requestLine: line)
            } catch {
                self.send(status: 400, body: "bad request\n", contentType: "text/plain; charset=utf-8", headOnly: false)
                return
            }
            let sample = self.provider()
            let age = max(0, self.now().timeIntervalSince1970 - self.receivedAt)
            let response = AgentHTTP.response(
                for: request,
                sample: sample,
                ageSeconds: age,
                instanceID: self.instanceID
            )
            self.send(
                status: response.status,
                body: request.headOnly ? "" : response.body,
                contentType: response.contentType,
                headOnly: request.headOnly
            )
        }
    }

    private var receivedAt: TimeInterval {
        // Sampling happens immediately before each response, so age is ~0.
        now().timeIntervalSince1970
    }

    private func send(status: Int, body: String, contentType: String, headOnly: Bool) {
        let payload = Data(body.utf8)
        let reason = Self.reason(status)
        let header = "HTTP/1.1 \(status) \(reason)\r\n" +
            "Content-Type: \(contentType)\r\n" +
            "Content-Length: \(payload.count)\r\n" +
            "Cache-Control: no-store\r\n" +
            "Connection: close\r\n\r\n"
        connection.send(content: Data(header.utf8), completion: .contentProcessed { _ in
            self.connection.send(content: payload, completion: .contentProcessed { _ in
                self.close()
            })
        })
    }

    private func close() {
        connection.cancel()
    }

    private static func reason(_ status: Int) -> String {
        switch status {
        case 200: return "OK"
        case 400: return "Bad Request"
        case 404: return "Not Found"
        case 405: return "Method Not Allowed"
        case 503: return "Service Unavailable"
        default: return "Error"
        }
    }
}
