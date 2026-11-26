import Foundation

public enum AppIdentity {
    public static let appGroup = "group.plus.agility.TelemetryDashboard"
    public static let serviceType = "_sparkesp32._tcp"
    public static let statPath = "/stat?v=2"
    public static let healthPath = "/healthz"
    public static let localMacID = "local-mac"

    public static func directory() -> URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)
    }
}
