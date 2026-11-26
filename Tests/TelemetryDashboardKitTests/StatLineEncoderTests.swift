import Foundation
import Testing
@testable import TelemetryDashboardKit

@Suite struct StatLineEncoderTests {
    @Test func encoderRoundTripsGoldenV2() throws {
        let line = "stat 6 91 46328 130661 60 410 1,1,1,2,0 spark-1a2b 2405 0"
        let sample = try StatLineParser().parse(line)
        #expect(try StatLineEncoder().encode(sample) == line)
    }

    @Test func encoderRoundTripsGoldenV1() throws {
        let line = "stat 6 91 46328 130661 60 410 1,1,1 spark-1a2b"
        let sample = try StatLineParser().parse(line)
        #expect(try StatLineEncoder().encode(sample) == line)
    }

    @Test func encoderNeverEmitsFakeZero() throws {
        let sample = TelemetrySample(version: .v2)
        #expect(try StatLineEncoder().encode(sample) == "stat - - - - - - - - - -")
    }

    @Test func encoderRespectsCoreCap() throws {
        let sample = TelemetrySample(cores: [UInt8](repeating: 50, count: 40), host: "h")
        let line = try StatLineEncoder().encode(sample)
        let cores = line.split(separator: " ")[7].split(separator: ",")
        #expect(cores.count == 32)
    }
}
