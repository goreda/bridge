// swift-tools-version:5.9
// Self-contained build for in2-324-r2: every module target below carries its own sources.
import PackageDescription

let package = Package(
    name: "in2-324-r2",
    targets: [
        .target(name: "GorAVCore", path: "Sources/GorAVCore"),
        .executableTarget(name: "run", dependencies: ["GorAVCore"], path: "Sources/run")
    ]
)
