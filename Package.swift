// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "TelemetryDashboard",
    platforms: [
        .iOS(.v27),
        .macOS(.v27)
    ],
    products: [
        .library(name: "TelemetryDashboardKit", targets: ["TelemetryDashboardKit"]),
        .library(name: "TelemetryDashboardUI", targets: ["TelemetryDashboardUI"])
    ],
    targets: [
        .target(
            name: "TelemetryDashboardKit",
            path: "Sources/TelemetryDashboardKit",
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .target(
            name: "TelemetryDashboardUI",
            dependencies: ["TelemetryDashboardKit"],
            path: "Sources/TelemetryDashboardUI",
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .testTarget(
            name: "TelemetryDashboardKitTests",
            dependencies: ["TelemetryDashboardKit"],
            path: "Tests/TelemetryDashboardKitTests",
            swiftSettings: [.swiftLanguageMode(.v6)]
        ),
        .testTarget(
            name: "TelemetryDashboardUITests",
            dependencies: ["TelemetryDashboardKit", "TelemetryDashboardUI"],
            path: "Tests/TelemetryDashboardUITests",
            swiftSettings: [.swiftLanguageMode(.v6)]
        )
    ]
)
