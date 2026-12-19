// swift-tools-version:5.9
// Self-contained build for 1ns-327: the module target carries the card's file (pure Swift, no
// Metal and no AppKit), the run target carries the card's tests. Nothing else is needed.
import PackageDescription

let package = Package(
    name: "1ns-327",
    targets: [
        .target(name: "GorAVMetalPresenter", path: "Sources/GorAVMetalPresenter"),
        .executableTarget(name: "run", dependencies: ["GorAVMetalPresenter"], path: "Sources/run")
    ]
)
