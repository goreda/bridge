// swift-tools-version: 5.9
import PackageDescription
// F3: products laid out one item per line, so a line starts with "targets:" BEFORE the real array.
let package = Package(
    name: "FixtureAnchor",
    products: [
        .library(
            name: "Low",
            targets: ["Low"]),
    ],
    targets: [
        .target(name: "Core", path: "Sources/Core"),
        .target(name: "High", dependencies: ["Core"], path: "Sources/High"),
        .target(name: "Low", dependencies: ["Core", "High"], path: "Sources/Low"),
    ]
)
