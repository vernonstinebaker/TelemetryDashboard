import Foundation
import Testing
@testable import TelemetryDashboardKit

@Suite struct SparkFetchingTests {
    @Test func fetcherParsesV2Body() throws {
        let line = "stat 6 91 46328 130661 60 410 1,1 spark-1a2b 2405 0\n"
        let sample = try SparkResponseValidator.validate(
            statusCode: 200,
            body: Data(line.utf8)
        )
        #expect(sample.version == .v2)
        #expect(sample.host == "spark-1a2b")
    }

    @Test func fetcherRejectsNon200() {
        #expect(throws: SparkFetchError.self) {
            try SparkResponseValidator.validate(statusCode: 503, body: Data("stale\n".utf8))
        }
    }

    @Test func fetcherRejectsOversizedBody() {
        let body = Data(String(repeating: "x", count: 513).utf8)
        #expect(throws: SparkFetchError.self) {
            try SparkResponseValidator.validate(statusCode: 200, body: body)
        }
    }

    @Test func fetcherRejectsEmptyBody() {
        #expect(throws: SparkFetchError.self) {
            try SparkResponseValidator.validate(statusCode: 200, body: Data())
        }
    }
}
