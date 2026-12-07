// swift-tools-version: 5.9
import PackageDescription
// F2: a plugin and a binary target are not read; the rest has edges.
let package = Package(
    name: "FixtureSkipped",
    targets: [
        .target(name: "Core", path: "Sources/Core"),
        .target(name: "Low", dependencies: ["Core"], path: "Sources/Low"),
        .plugin(name: "Gen", capability: .buildTool()),
        .binaryTarget(name: "Blob", path: "Blob.xcframework"),
    ]
)
