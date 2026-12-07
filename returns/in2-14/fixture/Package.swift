// swift-tools-version: 5.9
import PackageDescription
let package = Package(
    name: "Fixture",
    targets: [
        .target(name: "Core", path: "Sources/Core"),
        .target(name: "Render", dependencies: ["Core"], path: "Sources/Render"),
        .target(name: "Bad", dependencies: ["Render"], path: "Sources/Bad"),
    ]
)
