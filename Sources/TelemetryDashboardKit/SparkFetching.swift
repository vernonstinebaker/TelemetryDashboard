import Foundation

public protocol SparkFetching: Sendable {
    func fetch(from url: URL) async throws -> TelemetrySample
}

public enum SparkFetchError: Error, Equatable, Sendable {
    case badStatus(Int)
    case oversizedBody
    case emptyBody
    case invalidLine
}

/// Pure validation kept separate from URLSession so it can be tested without a
/// network. The Spark API body is one short stat line; anything else is
/// rejected rather than guessed at.
public enum SparkResponseValidator {
    public static let maximumBodyBytes = 512

    public static func validate(statusCode: Int, body: Data) throws -> TelemetrySample {
        guard statusCode == 200 else { throw SparkFetchError.badStatus(statusCode) }
        guard body.isEmpty == false else { throw SparkFetchError.emptyBody }
        guard body.count <= maximumBodyBytes else { throw SparkFetchError.oversizedBody }
        guard let text = String(data: body, encoding: .utf8) else {
            throw SparkFetchError.invalidLine
        }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.isEmpty == false else { throw SparkFetchError.emptyBody }
        return try StatLineParser().parse(trimmed)
    }
}

public struct URLSessionSparkFetcher: SparkFetching {
    private let session: URLSession

    public init(session: URLSession = .shared) {
        self.session = session
    }

    public func fetch(from url: URL) async throws -> TelemetrySample {
        var request = URLRequest(url: url)
        request.timeoutInterval = 2.5
        let (data, response) = try await session.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? -1
        return try SparkResponseValidator.validate(statusCode: status, body: data)
    }
}
