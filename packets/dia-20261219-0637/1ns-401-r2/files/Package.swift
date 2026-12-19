// swift-tools-version:5.9
// Self-contained build for 1ns-401-r2: every module target below carries its own sources.
import PackageDescription

let package = Package(
    name: "1ns-401-r2",
    targets: [
        .target(name: "GorAVSubtitles", path: "Sources/GorAVSubtitles"),
        .executableTarget(name: "run", dependencies: ["GorAVSubtitles"], path: "Sources/run")
    ]
)
