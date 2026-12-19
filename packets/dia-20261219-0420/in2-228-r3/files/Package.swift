// swift-tools-version:5.9
// Self-contained build for in2-228-r3: the module target below carries the card's file, the run target carries the card's tests.
// No other source from the private repository is needed.
import PackageDescription

let package = Package(
    name: "in2-228-r3",
    targets: [
        .target(name: "GorAVNativeProbeKit", path: "Sources/GorAVNativeProbeKit"),
        .executableTarget(name: "run", dependencies: ["GorAVNativeProbeKit"], path: "Sources/run")
    ]
)
