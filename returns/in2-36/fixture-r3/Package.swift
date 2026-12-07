// swift-tools-version: 5.9
import PackageDescription
let package = Package(
    name: "FixtureR3",
    products: [.library(name: "Low", targets: ["Low"])],
    targets: [
        .target(name: "Core", path: "Sources/Core"),
        .target(name: "High", dependencies: ["Core"], path: "Sources/High"),
        .target(name: "High2", dependencies: ["Core"], path: "Sources/High2"),
        // conditioned upward edge first, a second upward edge AFTER it (r2 dropped the second)
        .target(name: "Low",
                dependencies: ["Core", .target(name: "High", condition: .when(platforms: [.macOS])), "High2"],
                path: "Sources/Low"),
        .target(name: "Low2", dependencies: ["Core"], path: "Sources/Low2"),
        // package name differs from the map (alias to L2), depends down only
        .target(name: "GorAVAudioClockSwift", dependencies: ["Core", "Low"], path: "Sources/Clock"),
        // unmapped LIBRARY target: must WARN
        .target(name: "Stray", dependencies: ["Core"], path: "Sources/Stray"),
        // test and executable targets depending upward: exempt, pass, no WARN
        .testTarget(name: "CoreTests", dependencies: ["High", "Low"], path: "Tests/CoreTests"),
        .executableTarget(name: "tool", dependencies: [.target(name: "High", condition: .when(platforms: [.macOS])), "Low"], path: "Sources/tool"),
    ]
)
