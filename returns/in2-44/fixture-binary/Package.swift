// swift-tools-version: 5.9
import PackageDescription
// r5: a binary target and one library edge.
let package = Package(
    name: "FixtureBinary",
    targets: [
        .target(name: "Core", path: "Sources/Core"),
        .target(name: "Low", dependencies: ["Core"], path: "Sources/Low"),
        .binaryTarget(name: "Blob", path: "Blob.xcframework"),
    ]
)
