// swift-tools-version:5.9
import PackageDescription
let package = Package(
    name: "Fixture",
    targets: [
        .target(name: "TopLayer"),
        .target(name: "LowLayer", dependencies: ["TopLayer"]),
    ]
)
