import Foundation
import Testing
@testable import TelemetryDashboardKit

@Suite struct FreshnessTests {
    @Test func onlineUnderFiveSecondsAndStaleAtFiveSeconds() {
        #expect(Freshness.status(ageMilliseconds: 0) == .online)
        #expect(Freshness.status(ageMilliseconds: 4_999) == .online)
        #expect(Freshness.status(ageMilliseconds: 5_000) == .stale)
        #expect(Freshness.status(ageMilliseconds: 9_999) == .stale)
    }

    @Test func unknownAgeIsNotOnline() {
        #expect(Freshness.status(ageMilliseconds: nil) == .waiting)
        #expect(Freshness.status(ageMilliseconds: -1) == .waiting)
    }

    @Test func ageIsWrappedSafe() {
        let now = Date(timeIntervalSince1970: 1_000)
        let received = Date(timeIntervalSince1970: 997.5)
        #expect(Freshness.ageMilliseconds(from: received, now: now) == 2_500)
        #expect(Freshness.ageMilliseconds(from: now, now: now) == 0)
        #expect(Freshness.ageMilliseconds(from: nil, now: now) == nil)
        #expect(Freshness.ageMilliseconds(from: Date(timeIntervalSince1970: 1_001), now: now) == nil)
    }
}
