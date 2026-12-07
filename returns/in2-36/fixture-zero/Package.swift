// swift-tools-version: 5.9
import PackageDescription
// F2: targets are read, but none has a dependency: zero edges. A FAIL=0 result here proves nothing.
let package = Package(
    name: "FixtureZero",
    targets: [
        .target(name: "Core", path: "Sources/Core"),
        .target(name: "Low", path: "Sources/Low"),
    ]
)
