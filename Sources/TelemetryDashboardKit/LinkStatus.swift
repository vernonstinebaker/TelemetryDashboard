import Foundation

public enum LinkStatus: String, Sendable, Codable, Equatable {
    case waiting
    case online
    case stale
}

public enum TelemetrySource: String, Sendable, Codable, Equatable {
    case localMac
    case localAgent
    case sparkUSB
    case sparkWiFi
    case unknown
}

/// Display freshness rules shared by the dashboard, widgets and menu bar.
/// Spark's firmware leaves ONLINE at 5000 ms, so a sample is online strictly
/// younger than five seconds.
public enum Freshness {
    public static let onlineWindowMilliseconds = 5_000

    public static func status(ageMilliseconds: Int?) -> LinkStatus {
        guard let age = ageMilliseconds, age >= 0 else { return .waiting }
        return age < onlineWindowMilliseconds ? .online : .stale
    }

    public static func ageMilliseconds(from receivedAt: Date?, now: Date) -> Int? {
        guard let receivedAt else { return nil }
        let age = now.timeIntervalSince(receivedAt) * 1_000
        guard age.isFinite, age >= 0 else { return nil }
        return Int(min(age, Double(Int.max)))
    }
}
