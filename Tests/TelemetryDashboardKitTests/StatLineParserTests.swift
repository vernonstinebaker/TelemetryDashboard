import Foundation
import Testing
@testable import TelemetryDashboardKit

@Suite struct StatLineParserTests {
    private var parser: StatLineParser { StatLineParser() }

    private func fixture(_ name: String) throws -> String {
        let root = URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        let url = root.appendingPathComponent("Fixtures/\(name)")
        return try String(contentsOf: url, encoding: .utf8).trimmingCharacters(in: .newlines)
    }

    @Test func parserAcceptsGoldenV2() throws {
        let sample = try parser.parse(fixture("stat_v2_golden.txt"))
        #expect(sample.version == .v2)
        #expect(sample.cpu == 6)
        #expect(sample.gpu == 91)
        #expect(sample.memUsedMB == 46_328)
        #expect(sample.memTotalMB == 130_661)
        #expect(sample.temperatureC == 60)
        #expect(sample.powerDeciwatts == 410)
        #expect(sample.cores.count == 20)
        #expect(sample.cores.first == 1)
        #expect(sample.host == "spark-1a2b")
        #expect(sample.gpuMHz == 2405)
        #expect(sample.gpuStuck == false)
    }

    @Test func parserAcceptsGoldenV1() throws {
        let sample = try parser.parse(fixture("stat_v1_golden.txt"))
        #expect(sample.version == .v1)
        #expect(sample.cores == [1, 1, 1])
        #expect(sample.gpuMHz == nil)
        #expect(sample.gpuStuck == nil)
    }

    @Test func parserKeepsUnknownsNil() throws {
        let sample = try parser.parse("stat - - - - - - - - - -")
        #expect(sample.version == .v2)
        #expect(sample.cpu == nil)
        #expect(sample.gpu == nil)
        #expect(sample.memUsedMB == nil)
        #expect(sample.memTotalMB == nil)
        #expect(sample.temperatureC == nil)
        #expect(sample.powerDeciwatts == nil)
        #expect(sample.cores.isEmpty)
        #expect(sample.host == nil)
        #expect(sample.gpuMHz == nil)
        #expect(sample.gpuStuck == nil)
    }

    @Test func parserRejectsWrongTokenCount() {
        #expect(throws: StatParseError.self) {
            try parser.parse("stat 6 91 46328 130661 60 410 1,1,1 spark-1a2b 2405")
        }
        #expect(throws: StatParseError.self) {
            try parser.parse("stat 6 91")
        }
        #expect(throws: StatParseError.self) {
            try parser.parse("")
        }
    }

    @Test func parserRejectsOutOfRange() {
        #expect(throws: StatParseError.self) {
            try parser.parse("stat 101 0 1 1 0 0 - host 0 0")
        }
        #expect(throws: StatParseError.self) {
            try parser.parse("stat 0 0 1 1 151 0 - host 0 0")
        }
        #expect(throws: StatParseError.self) {
            try parser.parse("stat 0 0 1 1 0 100001 - host 0 0")
        }
    }

    @Test func parserRejectsOversizedLine() {
        let long = "stat 0 0 1 1 0 0 - host 0 0 " + String(repeating: "x", count: 300)
        #expect(throws: StatParseError.self) {
            try parser.parse(long)
        }
    }

    @Test func parserRejectsBadCoreList() {
        #expect(throws: StatParseError.self) {
            try parser.parse("stat 0 0 1 1 0 0 1,,2 host 0 0")
        }
        #expect(throws: StatParseError.self) {
            try parser.parse("stat 0 0 1 1 0 0 1,101 host 0 0")
        }
    }

    @Test func parserRejectsNonASCIIHost() {
        #expect(throws: StatParseError.self) {
            try parser.parse("stat 0 0 1 1 0 0 - høst 0 0")
        }
        #expect(throws: StatParseError.self) {
            try parser.parse("stat 0 0 1 1 0 0 - \(String(repeating: "h", count: 64)) 0 0")
        }
    }

    @Test func parserCapsCoresAt32() throws {
        let cores = (0..<40).map { _ in "50" }.joined(separator: ",")
        let sample = try parser.parse("stat 0 0 1 1 0 0 \(cores) host 0 0")
        #expect(sample.cores.count == 32)
        #expect(sample.cores.allSatisfy { $0 == 50 })
    }

    @Test func parserRejectsNonDecimalNumbers() {
        #expect(throws: StatParseError.self) {
            try parser.parse("stat 0x6 0 1 1 0 0 - host 0 0")
        }
        #expect(throws: StatParseError.self) {
            try parser.parse("stat +6 0 1 1 0 0 - host 0 0")
        }
    }
}
