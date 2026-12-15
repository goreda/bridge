// swift-tools-version:5.9
import PackageDescription

// Minimal package for the in2-6-r2 card: build the pinned seek module at gorav main 935c5c1a and drive the RUN5 shape.
// Only the compile closure of GorAVPlaybackCore is declared here. No CFFmpeg, no Metal, no AppKit, no other module.
let package = Package(
    name: "gorav-seek-run5",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "GorAVCAtomics", path: "Sources/GorAVCAtomics", publicHeadersPath: "."),
        .target(name: "GorAVCore", dependencies: ["GorAVCAtomics"], path: "Sources/GorAVCore"),
        .target(name: "GorAVNativeProbeKit", dependencies: ["GorAVCore"], path: "Sources/GorAVNativeProbeKit"),
        .target(name: "GorAVSubtitles", dependencies: ["GorAVCore"], path: "Sources/GorAVSubtitles"),
        .target(name: "GorAVPlaybackCore",
                dependencies: ["GorAVCAtomics", "GorAVCore", "GorAVNativeProbeKit", "GorAVSubtitles"],
                path: "Sources/GorAVPlaybackCore"),
        .executableTarget(name: "seek-run5-driver", dependencies: ["GorAVPlaybackCore"], path: "Sources/seek-run5-driver")
    ]
)
