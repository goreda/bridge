// swift-tools-version:5.9
// Self-contained build for in2-323: every module target below carries its own sources.
import PackageDescription

let package = Package(
    name: "in2-323",
    targets: [
        .target(name: "GorAVPlaybackCore", path: "Sources/GorAVPlaybackCore"),
        .executableTarget(name: "run", dependencies: ["GorAVPlaybackCore"], path: "Sources/run")
    ]
)
