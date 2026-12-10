// swift-tools-version:5.9
import PackageDescription
let package = Package(
    name: "Fixtures",
    targets: [
        .target(name: "FixA", dependencies: []),
        .target(name: "FixA", dependencies: []),
    ]
)
