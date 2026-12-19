// swift-tools-version:5.9
// Self-contained build for in2-227-r3: the module target below carries the card's file, the run target carries the card's tests.
// No other source from the private repository is needed.
import PackageDescription

let package = Package(
    name: "in2-227-r3",
    targets: [
        .target(name: "GorAVPlaybackCore", path: "Sources/GorAVPlaybackCore"),
        .executableTarget(name: "run", dependencies: ["GorAVPlaybackCore"], path: "Sources/run")
    ]
)
