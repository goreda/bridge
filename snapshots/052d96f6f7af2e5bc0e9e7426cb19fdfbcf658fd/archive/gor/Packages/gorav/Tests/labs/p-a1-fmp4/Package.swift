// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "LabBridgeDemuxA1FMP4",
    targets: [
        .target(name: "BridgeDemux"),
        .testTarget(
            name: "BridgeDemuxTests",
            dependencies: ["BridgeDemux"],
            resources: [.copy("Fixtures")]
        )
    ]
)
