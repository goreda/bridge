// swift-tools-version: 5.9
import PackageDescription
// r5: a plugin that depends on a target, and one library edge.
let package = Package(
    name: "FixturePlugin",
    targets: [
        .target(name: "Core", path: "Sources/Core"),
        .target(name: "Low", dependencies: ["Core"], path: "Sources/Low"),
        .plugin(name: "Gen", capability: .buildTool(), dependencies: [.target(name: "Core")]),
    ]
)
