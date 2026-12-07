// swift-tools-version: 5.9
import PackageDescription
let package = Package(
    name: "FixtureClean",
    targets: [
        .target(name: "Core", path: "Sources/Core"),
        .target(name: "Low", dependencies: ["Core"], path: "Sources/Low"),
        .target(name: "High", dependencies: ["Core", .target(name: "Low", condition: .when(platforms: [.macOS]))], path: "Sources/High"),
        .testTarget(name: "CoreTests", dependencies: ["High", "Low"], path: "Tests/CoreTests"),
    ]
)
