// swift-tools-version:5.9
import PackageDescription

// Package for card 1ns-325: build GorAVNativeProbeKit at gorav main 935c5c1a and drive the two
// FrameLeaseLedger transitions. Only this module's compile closure is declared: no CFFmpeg, no Metal,
// no AppKit, no other module. One command builds and runs: swift run lease-transition-checks
let package = Package(
    name: "gorav-lease-transition",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "GorAVCAtomics", path: "Sources/GorAVCAtomics", publicHeadersPath: "."),
        .target(name: "GorAVCore", dependencies: ["GorAVCAtomics"], path: "Sources/GorAVCore"),
        .target(name: "GorAVNativeProbeKit", dependencies: ["GorAVCore"], path: "Sources/GorAVNativeProbeKit"),
        .executableTarget(name: "lease-transition-checks", dependencies: ["GorAVNativeProbeKit"],
                          path: "Sources/lease-transition-checks")
    ]
)
