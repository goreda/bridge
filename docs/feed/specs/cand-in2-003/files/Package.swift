// swift-tools-version:5.9
// Self-contained build for cand-in2-003: the module target carries the card's file and the
// formatter it prints through; the run target carries the acceptance test. Nothing else.
import PackageDescription

let package = Package(
    name: "cand-in2-003",
    targets: [
        .target(name: "GorAVCore", path: "Sources/GorAVCore"),
        .executableTarget(name: "run", dependencies: ["GorAVCore"], path: "Sources/run")
    ]
)
