import Foundation
import Network
import TelemetryDashboardKit

/// Bounded HTTP/1.1 server for one stat feed. Only GET/HEAD are accepted, one
/// request per connection, with a small request-line cap, no request body, a
/// request deadline and a cap on concurrent connections.
public final class AgentServer: @unchecked Sendable {
    /// Returns the sample to serve and its age in seconds. Called on the
    /// server queue; it must be thread-safe and should be cached.
    public typealias Provider = @Sendable () -> (sample: TelemetrySample, ageSeconds: TimeInterval)

    static let maximumConnections = 32

    private let listener: NWListener
    /// The listener and every connection run on this one serial queue, so
    /// `connections` and per-connection state need no other locking.
    private let queue = DispatchQueue(label: "telemetry-agent.listener")
    private let provider: Provider
    private let instanceID: String
    private let requestTimeout: TimeInterval
    private var connections: [ObjectIdentifier: AgentConnection] = [:]

    public init(
        port: UInt16,
        bindAddress: String? = nil,
        instanceID: String,
        requestTimeout: TimeInterval = 5,
        provider: @escaping Provider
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
        self.requestTimeout = requestTimeout
    }

    /// The bound port once the listener is ready.
    public var port: UInt16? {
        listener.port?.rawValue
    }

    var openConnectionCount: Int {
        queue.sync { connections.count }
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
            guard let self else {
                connection.cancel()
                return
            }
            self.accept(connection)
        }
        listener.start(queue: queue)
    }

    /// Must not be called from the server queue.
    public func stop() {
        queue.sync {
            listener.cancel()
            for connection in Array(connections.values) {
                connection.close()
            }
        }
    }

    private func accept(_ connection: NWConnection) {
        guard connections.count < Self.maximumConnections else {
            connection.cancel()
            return
        }
        let agentConnection = AgentConnection(
            connection: connection,
            queue: queue,
            provider: provider,
            instanceID: instanceID,
            timeout: requestTimeout,
            onClose: { [weak self] closed in
                self?.connections[ObjectIdentifier(closed)] = nil
            }
        )
        connections[ObjectIdentifier(agentConnection)] = agentConnection
        agentConnection.start()
    }
}

/// Owned by `AgentServer.connections` until `close()`; its callbacks hold it
/// weakly, so a closed connection is freed even if a callback never fires.
private final class AgentConnection: @unchecked Sendable {
    private let connection: NWConnection
    private let queue: DispatchQueue
    private let provider: AgentServer.Provider
    private let instanceID: String
    private let timeout: TimeInterval
    private let onClose: (AgentConnection) -> Void
    private var buffer = Data()
    /// A timer source rather than `asyncAfter`, which would keep every
    /// cancelled work item queued until its deadline.
    private var deadline: DispatchSourceTimer?
    private var isClosed = false

    init(
        connection: NWConnection,
        queue: DispatchQueue,
        provider: @escaping AgentServer.Provider,
        instanceID: String,
        timeout: TimeInterval,
        onClose: @escaping (AgentConnection) -> Void
    ) {
        self.connection = connection
        self.queue = queue
        self.provider = provider
        self.instanceID = instanceID
        self.timeout = timeout
        self.onClose = onClose
    }

    func start() {
        let deadline = DispatchSource.makeTimerSource(queue: queue)
        deadline.schedule(deadline: .now() + timeout)
        deadline.setEventHandler { [weak self] in self?.close() }
        deadline.resume()
        self.deadline = deadline
        connection.start(queue: queue)
        receive()
    }

    func close() {
        guard isClosed == false else { return }
        isClosed = true
        deadline?.cancel()
        deadline = nil
        connection.cancel()
        onClose(self)
    }

    private func receive() {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 4_096) { [weak self] data, _, isComplete, error in
            guard let self, self.isClosed == false else { return }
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
        let line = String(decoding: buffer[..<newline], as: UTF8.self)
        buffer.removeAll()

        let request: AgentRequest
        do {
            request = try AgentHTTP.parse(requestLine: line)
        } catch {
            send(status: 400, body: "bad request\n", contentType: "text/plain; charset=utf-8")
            return
        }
        let snapshot = provider()
        let response = AgentHTTP.response(
            for: request,
            sample: snapshot.sample,
            ageSeconds: snapshot.ageSeconds,
            instanceID: instanceID
        )
        send(
            status: response.status,
            body: request.headOnly ? "" : response.body,
            contentType: response.contentType
        )
    }

    private func send(status: Int, body: String, contentType: String) {
        let payload = Data(body.utf8)
        let header = "HTTP/1.1 \(status) \(Self.reason(status))\r\n" +
            "Content-Type: \(contentType)\r\n" +
            "Content-Length: \(payload.count)\r\n" +
            "Cache-Control: no-store\r\n" +
            "Connection: close\r\n\r\n"
        connection.send(content: Data(header.utf8) + payload, completion: .contentProcessed { [weak self] _ in
            self?.close()
        })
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
