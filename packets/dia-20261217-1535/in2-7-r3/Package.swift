// swift-tools-version:5.9
import PackageDescription

// Minimal package for the in2-7 card: the DemuxerPolicy source at goreda/gorav main dc5a15bb,
// with the compile closure that source needs and nothing else.
// Declared targets: the C atomics module, the two GorAVCore files DemuxerPolicy reaches into,
// and the GorAVNativeProbeKit file itself. No CFFmpeg, no adapter, no Metal, no AppKit.
let package = Package(
    name: "gorav-demuxer-policy-closure",
    platforms: [.macOS(.v13)],
    targets: [
        .target(name: "GorAVCAtomics", path: "Sources/GorAVCAtomics", publicHeadersPath: "."),
        .target(name: "GorAVCore", dependencies: ["GorAVCAtomics"], path: "Sources/GorAVCore"),
        .target(name: "GorAVNativeProbeKit", dependencies: ["GorAVCore"], path: "Sources/GorAVNativeProbeKit"),
        .executableTarget(name: "demuxer-policy-check", dependencies: ["GorAVCore", "GorAVNativeProbeKit"], path: "Sources/demuxer-policy-check")
    ]
)
